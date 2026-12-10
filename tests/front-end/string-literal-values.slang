// Test that string literal parsing produces correct values

//TEST:INTERPRET(filecheck=CHECK):  -warnings-as-errors all
void main()
{
    // ASCII characters

    printf("'%s'\n", " X]~");
    //CHECK: ' X]~'
    // UNICODE characters

    printf("'%s'\n", "ä€☺􏿽");
    //CHECK: 'ä€☺􏿽'

    // Many single-character escapes
    printf("'%s'\n", "\'\"\?\n123");
    //CHECK: ''"?
    //CHECK: 123'


    // octal numbers
    printf("'%s'\n", "\110\145\154\154\1571");
    //CHECK: 'Hello1'

    // hex numbers
    printf("'%s'\n", "\x48\x65\x6C\x6C\x{6F}2");
    //CHECK: 'Hello2'

    // hex-encoded UTF-8
    printf("'%s'\n", "\xF0\x9F\x98\x{8A}");
    //CHECK: '😊'

    // unicode code points
    printf("'%s'\n", "\u{1F60A}\u00E4\u20AC\U0010FFFD");
    //CHECK: '😊ä€􏿽'

    // An unbraced unicode escape reads exactly 4 ('\u') or 8 ('\U') hex digits, so a
    // hex digit right after it is a separate character.
    printf("'%s'\n", "\u00B0C \U000000E4BC");
    //CHECK: '°C äBC'
}
