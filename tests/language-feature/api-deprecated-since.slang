//DIAGNOSTIC_TEST:SIMPLE(diag=LEGACY): -std legacy
//DIAGNOSTIC_TEST:SIMPLE(diag=V2025): -std 2025
//DIAGNOSTIC_TEST:SIMPLE(diag=V2026): -std 2026 -DCHECK_2026

// This test verifies that a use of a declaration tagged with
// [DeprecatedSince] is a warning and a use of a declaration tagged with
// [RemovedSince] is an error, from the given language version on, and that
// [RemovedSince] overrides [DeprecatedSince] when both apply. It covers
// functions, type aliases, structures, extensions, enumerations and
// enumeration values.

import "api-deprecated-since-helper";

[DeprecatedSince(2025, "This will be removed in Slang 2026. Please switch to newFunction().")]
[RemovedSince(2026, "Use newFunction(), instead.")]
int oldFunction()
{
    return 0;
}

int newFunction()
{
    return 0;
}

[DeprecatedSince(2025, "Use int.")]
typealias OldTypeAlias = int;

[DeprecatedSince(2026, "Use NewStruct.")]
struct OldStruct
{
    int value;
}

struct NewStruct
{
    int value;
}

// The attributes on an extension apply to each use of its members.
[DeprecatedSince(2025, "Use NewStruct.value.")]
[RemovedSince(2026, "Use NewStruct.value.")]
extension NewStruct
{
    int oldGetValue()
    {
        return value;
    }

    // The generic parameters of a member are not members of the extension,
    // so their uses are not diagnosed.
    T oldGeneric<T>(T x)
    {
        T y = x;
        return y;
    }

    int oldCount<let N : int>()
    {
        return N;
    }

    // An attribute on a member that does not apply yet does not hide an
    // applicable attribute on the extension.
    [RemovedSince(2030, "Use NewStruct.value.")]
    int laterRemoved()
    {
        return value;
    }

    [DeprecatedSince(2030, "Use NewStruct.value.")]
    int laterDeprecated()
    {
        return value;
    }

    // An applicable attribute on a member supplies the message.
    [DeprecatedSince(2025, "Read NewStruct.value directly.")]
    int ownMessage()
    {
        return value;
    }

    // The case aliases of an unscoped enum are members of the extension.
    [UnscopedEnum]
    enum ExtensionFlags
    {
        ExtensionFlag,
    }
}

struct GenericBox<T>
{
    T value;
}

[DeprecatedSince(2025, "Use GenericBox.value.")]
extension<T> GenericBox<T>
{
    T oldGet()
    {
        return value;
    }
}

[DeprecatedSince(2025, "Use NewEnum.")]
[RemovedSince(2026, "Use NewEnum.")]
enum OldEnum
{
    Value,
}

enum NewEnum
{
    [DeprecatedSince(2025, "Use NewEnum.NewValue.")]
    OldValue,

    [DeprecatedSince(2025, "Use NewEnum.NewValue.")]
    [RemovedSince(2026, "Use NewEnum.NewValue.")]
    RemovedValue,

    NewValue,
}

[UnscopedEnum]
enum LegacyFlags
{
    [DeprecatedSince(2025, "Use LegacyNewFlag.")]
    [RemovedSince(2026, "Use LegacyNewFlag.")]
    LegacyOldFlag,

    LegacyNewFlag,
}

[DeprecatedSince(2025, "Use NewEnum.")]
[UnscopedEnum]
enum OldFlags
{
    OldFlag,

    [RemovedSince(2026, "Use NewEnum.NewValue.")]
    OldRemovedFlag,
}

// The annotations of a prefix are positioned relative to the preceding line
// that is not an annotation of that same prefix, so each language version
// that expects diagnostics checks its own copy of the uses. The LEGACY run
// checks the first copy and expects no diagnostics.
#ifndef CHECK_2026
[numthreads(1, 1, 1)]
void main()
{
    int a = oldFunction();
//V2025:    ^^^^^^^^^^^ use of deprecated declaration
//V2025:    ^^^^^^^^^^^ oldFunction has been deprecated since language version '2025': This will be removed in Slang 2026. Please switch to newFunction().

    int b = newFunction();

    var c : OldTypeAlias = 0;
//V2025:    ^^^^^^^^^^^^ use of deprecated declaration
//V2025:    ^^^^^^^^^^^^ OldTypeAlias has been deprecated since language version '2025': Use int.

    var d : OldStruct;

    var e : NewStruct = { 1 };
    int f = e.oldGetValue();
//V2025:      ^^^^^^^^^^^ use of deprecated declaration
//V2025:      ^^^^^^^^^^^ oldGetValue has been deprecated since language version '2025': Use NewStruct.value.

    int r = e.oldGeneric(1);
//V2025:      ^^^^^^^^^^ use of deprecated declaration
//V2025:      ^^^^^^^^^^ oldGeneric has been deprecated since language version '2025': Use NewStruct.value.

    int s = e.laterRemoved();
//V2025:      ^^^^^^^^^^^^ use of deprecated declaration
//V2025:      ^^^^^^^^^^^^ laterRemoved has been deprecated since language version '2025': Use NewStruct.value.

    int t = e.laterDeprecated();
//V2025:      ^^^^^^^^^^^^^^^ use of deprecated declaration
//V2025:      ^^^^^^^^^^^^^^^ laterDeprecated has been deprecated since language version '2025': Use NewStruct.value.

    int u = e.ownMessage();
//V2025:      ^^^^^^^^^^ use of deprecated declaration
//V2025:      ^^^^^^^^^^ ownMessage has been deprecated since language version '2025': Read NewStruct.value directly.

    var w = NewStruct.ExtensionFlag;
//V2025:              ^^^^^^^^^^^^^ use of deprecated declaration
//V2025:              ^^^^^^^^^^^^^ ExtensionFlag has been deprecated since language version '2025': Use NewStruct.value.

    var g : GenericBox<int> = { 1 };
    int h = g.oldGet();
//V2025:      ^^^^^^ use of deprecated declaration
//V2025:      ^^^^^^ oldGet has been deprecated since language version '2025': Use GenericBox.value.

    var i : OldEnum = OldEnum.Value;
//V2025:    ^^^^^^^ use of deprecated declaration
//V2025:    ^^^^^^^ OldEnum has been deprecated since language version '2025': Use NewEnum.
//V2025:              ^^^^^^^ use of deprecated declaration
//V2025:              ^^^^^^^ OldEnum has been deprecated since language version '2025': Use NewEnum.

    var j = NewEnum.OldValue;
//V2025:            ^^^^^^^^ use of deprecated declaration
//V2025:            ^^^^^^^^ OldValue has been deprecated since language version '2025': Use NewEnum.NewValue.

    var k = NewEnum.RemovedValue;
//V2025:            ^^^^^^^^^^^^ use of deprecated declaration
//V2025:            ^^^^^^^^^^^^ RemovedValue has been deprecated since language version '2025': Use NewEnum.NewValue.

    var l = NewEnum.NewValue;

    var m : LegacyFlags = LegacyOldFlag;
//V2025:                  ^^^^^^^^^^^^^ use of deprecated declaration
//V2025:                  ^^^^^^^^^^^^^ LegacyOldFlag has been deprecated since language version '2025': Use LegacyNewFlag.

    var n : LegacyFlags = LegacyNewFlag;

    var o = OldFlag;
//V2025:    ^^^^^^^ use of deprecated declaration
//V2025:    ^^^^^^^ OldFlag has been deprecated since language version '2025': Use NewEnum.

    var v = OldRemovedFlag;
//V2025:    ^^^^^^^^^^^^^^ use of deprecated declaration
//V2025:    ^^^^^^^^^^^^^^ OldRemovedFlag has been deprecated since language version '2025': Use NewEnum.

    var p : OldHelperStruct;

    var q : NewHelperStruct;
}
#else
[numthreads(1, 1, 1)]
void main()
{
    int a = oldFunction();
//V2026:    ^^^^^^^^^^^ use of removed declaration
//V2026:    ^^^^^^^^^^^ oldFunction has been removed since language version '2026': Use newFunction(), instead.

    int b = newFunction();

    var c : OldTypeAlias = 0;
//V2026:    ^^^^^^^^^^^^ use of deprecated declaration
//V2026:    ^^^^^^^^^^^^ OldTypeAlias has been deprecated since language version '2025': Use int.

    var d : OldStruct;
//V2026:    ^^^^^^^^^ use of deprecated declaration
//V2026:    ^^^^^^^^^ OldStruct has been deprecated since language version '2026': Use NewStruct.

    var e : NewStruct = { 1 };
    int f = e.oldGetValue();
//V2026:      ^^^^^^^^^^^ use of removed declaration
//V2026:      ^^^^^^^^^^^ oldGetValue has been removed since language version '2026': Use NewStruct.value.

    int r = e.oldGeneric(1);
//V2026:      ^^^^^^^^^^ use of removed declaration
//V2026:      ^^^^^^^^^^ oldGeneric has been removed since language version '2026': Use NewStruct.value.

    int s = e.laterRemoved();
//V2026:      ^^^^^^^^^^^^ use of removed declaration
//V2026:      ^^^^^^^^^^^^ laterRemoved has been removed since language version '2026': Use NewStruct.value.

    int t = e.laterDeprecated();
//V2026:      ^^^^^^^^^^^^^^^ use of removed declaration
//V2026:      ^^^^^^^^^^^^^^^ laterDeprecated has been removed since language version '2026': Use NewStruct.value.

    int u = e.ownMessage();
//V2026:      ^^^^^^^^^^ use of removed declaration
//V2026:      ^^^^^^^^^^ ownMessage has been removed since language version '2026': Use NewStruct.value.

    var w = NewStruct.ExtensionFlag;
//V2026:              ^^^^^^^^^^^^^ use of removed declaration
//V2026:              ^^^^^^^^^^^^^ ExtensionFlag has been removed since language version '2026': Use NewStruct.value.

    var g : GenericBox<int> = { 1 };
    int h = g.oldGet();
//V2026:      ^^^^^^ use of deprecated declaration
//V2026:      ^^^^^^ oldGet has been deprecated since language version '2025': Use GenericBox.value.

    var i : OldEnum = OldEnum.Value;
//V2026:    ^^^^^^^ use of removed declaration
//V2026:    ^^^^^^^ OldEnum has been removed since language version '2026': Use NewEnum.
//V2026:              ^^^^^^^ use of removed declaration
//V2026:              ^^^^^^^ OldEnum has been removed since language version '2026': Use NewEnum.

    var j = NewEnum.OldValue;
//V2026:            ^^^^^^^^ use of deprecated declaration
//V2026:            ^^^^^^^^ OldValue has been deprecated since language version '2025': Use NewEnum.NewValue.

    var k = NewEnum.RemovedValue;
//V2026:            ^^^^^^^^^^^^ use of removed declaration
//V2026:            ^^^^^^^^^^^^ RemovedValue has been removed since language version '2026': Use NewEnum.NewValue.

    var l = NewEnum.NewValue;

    var m : LegacyFlags = LegacyOldFlag;
//V2026:                  ^^^^^^^^^^^^^ use of removed declaration
//V2026:                  ^^^^^^^^^^^^^ LegacyOldFlag has been removed since language version '2026': Use LegacyNewFlag.

    var n : LegacyFlags = LegacyNewFlag;

    var o = OldFlag;
//V2026:    ^^^^^^^ use of deprecated declaration
//V2026:    ^^^^^^^ OldFlag has been deprecated since language version '2025': Use NewEnum.

    var v = OldRemovedFlag;
//V2026:    ^^^^^^^^^^^^^^ use of removed declaration
//V2026:    ^^^^^^^^^^^^^^ OldRemovedFlag has been removed since language version '2026': Use NewEnum.NewValue.

    var p : OldHelperStruct;
//V2026:    ^^^^^^^^^^^^^^^ use of deprecated declaration
//V2026:    ^^^^^^^^^^^^^^^ OldHelperStruct has been deprecated since language version '2026': Use NewHelperStruct.

    var q : NewHelperStruct;
}
#endif
