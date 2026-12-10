//DIAGNOSTIC_TEST:SIMPLE(diag=LEGACY): -std legacy -DTEST_VERSION=0
//DIAGNOSTIC_TEST:SIMPLE(diag=V2025): -std 2025 -DTEST_VERSION=2025
//DIAGNOSTIC_TEST:SIMPLE(diag=V2026): -std 2026 -DTEST_VERSION=2026

// This test verifies that [DeprecatedSince] warns only when the module is compiled
// with the given language version or later, on each kind of declaration it can mark,
// and that an applicable [RemovedSince] overrides it. The legacy run reports only
// the unversioned [deprecated] attribute and [DeprecatedSince(-1, ...)].

[DeprecatedSince(2025, "This will be removed in Slang 2026. Use newFunction() instead.")]
[RemovedSince(2026, "Use newFunction() instead.")]
int oldFunction()
{
    return 0;
}

[DeprecatedSince(2025, "Use int instead.")]
typealias OldAlias = int;

[DeprecatedSince(2025, "Use NewStruct instead.")]
struct OldStruct
{
    int value;
}

[DeprecatedSince(-1, "Deprecated in all language versions.")]
struct AlwaysDeprecatedStruct
{
    int value;
}

[DeprecatedSince(2027, "Not deprecated before Slang 2027.")]
struct FutureDeprecatedStruct
{
    int value;
}

// When both apply, the versioned deprecation is reported instead of the unversioned one.
[deprecated("Unversioned deprecation.")]
[DeprecatedSince(2025, "Versioned deprecation.")]
struct DoublyDeprecatedStruct
{
    int value;
}

struct Thing
{
    int value;
}

// The attributes of an extension apply to the members it declares.
[DeprecatedSince(2025, "Use Thing.value instead.")]
[RemovedSince(2026, "Use Thing.value instead.")]
extension Thing
{
    int getValue()
    {
        return value;
    }
}

// The removal of an extension overrides the deprecation of its member.
[RemovedSince(2026, "Use Thing.value instead.")]
extension Thing
{
    [DeprecatedSince(2025, "Use Thing.value instead.")]
    int getValueAgain()
    {
        return value;
    }
}

[DeprecatedSince(2026, "Use NewEnum instead.")]
enum OldEnum
{
    Value,
}

enum Color
{
    Red,
    [DeprecatedSince(2025, "Use Color.Red instead.")]
    Crimson,
    [DeprecatedSince(2025, "Use Color.Red instead.")]
    [RemovedSince(2026, "Use Color.Red instead.")]
    Scarlet,
}

// An unqualified use of an unscoped enum case names neither the case nor its enum.
[UnscopedEnum]
enum Shade
{
    Light,
    [DeprecatedSince(2025, "Use Light instead.")]
    Pale,
}

[UnscopedEnum]
[DeprecatedSince(2025, "Use Shade instead.")]
[RemovedSince(2026, "Use Shade instead.")]
enum OldShade
{
    Dark,
}

#if TEST_VERSION == 2025

[DeprecatedSince(-2, "Min-1")]
/*V2025:
 ^^^^^^^^^^^^^^^ 'DeprecatedSince' argument 'version' is outside allowed range
 ^^^^^^^^^^^^^^^ valid range: [-1, 9999]
*/
struct DeprecatedStructSinceMinMinus1
{
}

void useDeclarations(Thing thing)
{
    int a = oldFunction();
//V2025:    ^^^^^^^^^^^ use of deprecated declaration
//V2025:    ^^^^^^^^^^^ oldFunction has been deprecated since language version '2025': This will be removed in Slang 2026. Use newFunction() instead.

    OldAlias b;
/*V2025:
    ^^^^^^^^ use of deprecated declaration
    ^^^^^^^^ OldAlias has been deprecated since language version '2025': Use int instead.
*/

    OldStruct c;
/*V2025:
    ^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^ OldStruct has been deprecated since language version '2025': Use NewStruct instead.
*/

    FutureDeprecatedStruct d;

    AlwaysDeprecatedStruct k;
/*V2025:
    ^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^^^^^^^^^^^^^^ AlwaysDeprecatedStruct has been deprecated since language version '-1': Deprecated in all language versions.
*/

    DoublyDeprecatedStruct e;
/*V2025:
    ^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^^^^^^^^^^^^^^ DoublyDeprecatedStruct has been deprecated since language version '2025': Versioned deprecation.
*/

    int f = thing.getValue();
//V2025:          ^^^^^^^^ use of deprecated declaration
//V2025:          ^^^^^^^^ getValue has been deprecated since language version '2025': Use Thing.value instead.

    int g = thing.getValueAgain();
//V2025:          ^^^^^^^^^^^^^ use of deprecated declaration
//V2025:          ^^^^^^^^^^^^^ getValueAgain has been deprecated since language version '2025': Use Thing.value instead.

    OldEnum h;

    Color i = Color.Crimson;
//V2025:            ^^^^^^^ use of deprecated declaration
//V2025:            ^^^^^^^ Crimson has been deprecated since language version '2025': Use Color.Red instead.

    Color j = Color.Scarlet;
//V2025:            ^^^^^^^ use of deprecated declaration
//V2025:            ^^^^^^^ Scarlet has been deprecated since language version '2025': Use Color.Red instead.

    Shade m = Pale;
//V2025:      ^^^^ use of deprecated declaration
//V2025:      ^^^^ Pale has been deprecated since language version '2025': Use Light instead.

    var l = Dark;
//V2025:    ^^^^ use of deprecated declaration
//V2025:    ^^^^ Dark has been deprecated since language version '2025': Use Shade instead.
}

#elif TEST_VERSION == 2026

void useDeclarations(Thing thing)
{
    int a = oldFunction();
//V2026:    ^^^^^^^^^^^ use of removed declaration
//V2026:    ^^^^^^^^^^^ oldFunction has been removed since language version '2026': Use newFunction() instead.

    OldAlias b;
/*V2026:
    ^^^^^^^^ use of deprecated declaration
    ^^^^^^^^ OldAlias has been deprecated since language version '2025': Use int instead.
*/

    OldStruct c;
/*V2026:
    ^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^ OldStruct has been deprecated since language version '2025': Use NewStruct instead.
*/

    FutureDeprecatedStruct d;

    AlwaysDeprecatedStruct k;
/*V2026:
    ^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^^^^^^^^^^^^^^ AlwaysDeprecatedStruct has been deprecated since language version '-1': Deprecated in all language versions.
*/

    DoublyDeprecatedStruct e;
/*V2026:
    ^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^^^^^^^^^^^^^^ DoublyDeprecatedStruct has been deprecated since language version '2025': Versioned deprecation.
*/

    int f = thing.getValue();
//V2026:          ^^^^^^^^ use of removed declaration
//V2026:          ^^^^^^^^ getValue has been removed since language version '2026': Use Thing.value instead.

    int g = thing.getValueAgain();
//V2026:          ^^^^^^^^^^^^^ use of removed declaration
//V2026:          ^^^^^^^^^^^^^ getValueAgain has been removed since language version '2026': Use Thing.value instead.

    OldEnum h;
/*V2026:
    ^^^^^^^ use of deprecated declaration
    ^^^^^^^ OldEnum has been deprecated since language version '2026': Use NewEnum instead.
*/

    Color i = Color.Crimson;
//V2026:            ^^^^^^^ use of deprecated declaration
//V2026:            ^^^^^^^ Crimson has been deprecated since language version '2025': Use Color.Red instead.

    Color j = Color.Scarlet;
//V2026:            ^^^^^^^ use of removed declaration
//V2026:            ^^^^^^^ Scarlet has been removed since language version '2026': Use Color.Red instead.

    Shade m = Pale;
//V2026:      ^^^^ use of deprecated declaration
//V2026:      ^^^^ Pale has been deprecated since language version '2025': Use Light instead.

    var l = Dark;
//V2026:    ^^^^ use of removed declaration
//V2026:    ^^^^ Dark has been removed since language version '2026': Use Shade instead.
}

#else

void useDeclarations(Thing thing)
{
    int a = oldFunction();
    OldAlias b;
    OldStruct c;
    FutureDeprecatedStruct d;

    AlwaysDeprecatedStruct k;
/*LEGACY:
    ^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^^^^^^^^^^^^^^ AlwaysDeprecatedStruct has been deprecated since language version '-1': Deprecated in all language versions.
*/

    DoublyDeprecatedStruct e;
/*LEGACY:
    ^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^^^^^^^^^^^^^^ DoublyDeprecatedStruct has been deprecated: Unversioned deprecation.
*/

    int f = thing.getValue();
    int g = thing.getValueAgain();
    OldEnum h;
    Color i = Color.Crimson;
    Color j = Color.Scarlet;
    Shade m = Pale;
    var l = Dark;
}

#endif
