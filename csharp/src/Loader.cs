using System.Reflection;
using System.Runtime.InteropServices;

namespace RiceMath.LinalgSmall;

internal static class Loader
{
    internal const string Name = "ricemath_linalg_small_capi";
    internal const string Variable = "RICEMATH_LINALG_SMALL_LIB";

    private static readonly object Gate = new();
    private static bool registered;

    internal static string FileName =>
        OperatingSystem.IsWindows() ? Name + ".dll"
        : OperatingSystem.IsMacOS() ? "lib" + Name + ".dylib"
        : "lib" + Name + ".so";

    internal static void Register()
    {
        lock (Gate)
        {
            if (registered)
            {
                return;
            }

            NativeLibrary.SetDllImportResolver(typeof(Loader).Assembly, Resolve);
            registered = true;
        }
    }

    private static string RuntimeIdentifier()
    {
        string os = OperatingSystem.IsWindows() ? "win" : OperatingSystem.IsMacOS() ? "osx" : "linux";
        string arch = RuntimeInformation.OSArchitecture switch
        {
            Architecture.Arm64 => "arm64",
            Architecture.X64 => "x64",
            var other => other.ToString().ToLowerInvariant(),
        };
        return os + "-" + arch;
    }

    private static IntPtr Resolve(string libraryName, Assembly assembly, DllImportSearchPath? searchPath)
    {
        if (libraryName != Name)
        {
            return IntPtr.Zero;
        }

        string? fromEnvironment = Environment.GetEnvironmentVariable(Variable);
        if (!string.IsNullOrWhiteSpace(fromEnvironment)
            && NativeLibrary.TryLoad(Path.GetFullPath(fromEnvironment), out IntPtr handle))
        {
            return handle;
        }

        string packaged = Path.Combine(AppContext.BaseDirectory, "runtimes", RuntimeIdentifier(), "native", FileName);
        if (File.Exists(packaged) && NativeLibrary.TryLoad(packaged, out handle))
        {
            return handle;
        }

        if (NativeLibrary.TryLoad(FileName, assembly, searchPath, out handle))
        {
            return handle;
        }

        throw new DllNotFoundException(
            $"Cannot load {FileName}. Set the environment variable {Variable} to the full path of {FileName}.");
    }
}
