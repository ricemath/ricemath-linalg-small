//! Reads python/README.md and checks the install section: the `PyPI` install line comes first,
//! the page does not say the package is unpublished, and the source build is kept as a second part.

use std::fs;
use std::path::Path;

const INSTALL_LINE: &str = "pip install pyrmathlinalgsmall==0.1.0";
const UNPUBLISHED: &str = "Nothing is published";

fn check_install_page(text: &str) -> Result<(), String> {
    let install_section = text
        .find("## Install")
        .ok_or("the install section is missing")?;
    let install_at = text
        .find(INSTALL_LINE)
        .ok_or("the install line pip install pyrmathlinalgsmall==0.1.0 is missing")?;
    if install_at < install_section {
        return Err("the install line is not in the install section".into());
    }
    if text.to_lowercase().contains("not published") || text.contains(UNPUBLISHED) {
        return Err("the page says that the package is not published".into());
    }
    let source_at = text
        .find("### Build from the source")
        .ok_or("the source build part is missing")?;
    if source_at < install_at {
        return Err("the source build comes before the PyPI install".into());
    }
    if !text[source_at..].contains("python3 python/build_backend.py target/python-wheel") {
        return Err("the source build command is missing".into());
    }
    Ok(())
}

// The unpacked crate of the package gate has no python/ folder; the full repository gate runs these checks.
fn page() -> Option<String> {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("python/README.md");
    fs::read_to_string(&path).ok()
}

#[test]
fn python_page_has_pypi_install_line_before_source_build() {
    let Some(text) = page() else {
        return;
    };
    assert_eq!(check_install_page(&text), Ok(()));
    let install_at = text.find(INSTALL_LINE).unwrap();
    let source_at = text.find("### Build from the source").unwrap();
    assert!(install_at < source_at);
}

#[test]
fn python_page_does_not_say_the_package_is_unpublished() {
    let Some(text) = page() else {
        return;
    };
    assert!(!text.contains(UNPUBLISHED));
    assert!(!text.to_lowercase().contains("not published"));
}

#[test]
fn python_page_source_build_commands_are_from_the_root() {
    let Some(text) = page() else {
        return;
    };
    let source_at = text.find("### Build from the source").unwrap();
    assert!(text[source_at..].contains("fresh clone of the repository"));
    assert!(
        Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("python/build_backend.py")
            .is_file()
            || !Path::new(env!("CARGO_MANIFEST_DIR"))
                .join("python")
                .is_dir()
    );
}

#[test]
fn check_fails_when_install_line_is_missing() {
    let Some(text) = page() else {
        return;
    };
    let text = text.replace(INSTALL_LINE, "pip install ./python");
    assert!(check_install_page(&text).is_err());
}

#[test]
fn check_fails_when_page_says_unpublished() {
    let Some(text) = page() else {
        return;
    };
    let text = format!("{text}\nNothing is published.\n");
    assert!(check_install_page(&text).is_err());
}
