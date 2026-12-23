package com.ricemath.linalgsmall;

/** A rejected call, with the kind, argument, and reason from the C error detail. */
public final class LinalgException extends RuntimeException {
    private static final long serialVersionUID = 1L;

    /** Error kinds in the C interface. */
    public enum Kind {
        /** Invalid input, including a singular solve. */ INPUT,
        /** An input or output length is wrong. */ LENGTH,
        /** A size or exact value does not fit. */ OVERFLOW,
        /** A required pointer or Java array is null. */ NULL_POINTER,
        /** An internal native error occurred. */ INTERNAL
    }

    /** C error category. */
    private final Kind kind;
    /** C argument name. */
    private final String argument;
    /** C reason text. */
    private final String reason;

    LinalgException(Kind kind, String argument, String reason) {
        super(kind + " " + argument + ": " + reason);
        this.kind = kind;
        this.argument = argument;
        this.reason = reason;
    }

    /** Return the error kind. For example, an empty 1 by 1 matrix gives LENGTH.
     * @return the kind; this method does not throw
     */
    public Kind kind() { return kind; }

    /** Return the C argument field. For example, a wrong matrix length names a.
     * @return the argument; this method does not throw
     */
    public String argument() { return argument; }

    /** Return the C reason field. For example, a wrong length gives "wrong length".
     * @return the reason; this method does not throw
     */
    public String reason() { return reason; }
}
