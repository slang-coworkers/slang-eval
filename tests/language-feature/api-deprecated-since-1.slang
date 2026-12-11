//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// This test verifies various things that can be marked as deprecated.

[DeprecatedSince(-1, "This interface is deprecated")]
interface IDeprecated
{

}

struct UserOfDeprecatedInterface : IDeprecated
//CHECK:                           ^^^^^^^^^^^ use of deprecated declaration
//CHECK:                           ^^^^^^^^^^^ IDeprecated has been deprecated since language version '-1': This interface is deprecated
{

};

[DeprecatedSince(-1, "This struct is deprecated")]
struct DeprecatedStruct
{

    [DeprecatedSince(-1, "This field is deprecated")]
    int deprecatedField;


    __init(int initialFieldValue)
    {
        deprecatedField = initialFieldValue;
//CHECK:^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:^^^^^^^^^^^^^^^ deprecatedField has been deprecated since language version '-1': This field is deprecated
    }

    [mutating]
    void decrementDeprecatedField()
    {
        --deprecatedField;
//CHECK:  ^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:  ^^^^^^^^^^^^^^^ deprecatedField has been deprecated since language version '-1': This field is deprecated
    }
}

extension DeprecatedStruct
//CHECK:  ^^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:  ^^^^^^^^^^^^^^^^ DeprecatedStruct has been deprecated since language version '-1': This struct is deprecated
{
    [DeprecatedSince(-1, "This extension-provided member function is deprecated")]
    void deprecatedExtendedFunction()
    {
    }

    [mutating]
    void incrementDeprecatedField()
    {
        ++deprecatedField;
//CHECK:  ^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:  ^^^^^^^^^^^^^^^ deprecatedField has been deprecated since language version '-1': This field is deprecated
    }
}

[DeprecatedSince(-1, "This function overload is deprecated")]
void someFunction(int a)
{
}

// not deprecated
void someFunction(double a)
{
}

[DeprecatedSince(-1, "This typealias is deprecated")]
typealias DeprecatedTypeDef = int;

[DeprecatedSince(-1, "This enum is deprecated")]
enum DeprecatedEnum
{
    DeprecatedValue, // note: enum values cannot be decorated with attributes
};

[numthreads(1,1,1)]
void main(uint3 threadId : SV_DispatchThreadID)
{
    var v : DeprecatedTypeDef;
//CHECK:    ^^^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:    ^^^^^^^^^^^^^^^^^ DeprecatedTypeDef has been deprecated since language version '-1': This typealias is deprecated

    var s : DeprecatedStruct;
//CHECK:    ^^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:    ^^^^^^^^^^^^^^^^ DeprecatedStruct has been deprecated since language version '-1': This struct is deprecated

    s.deprecatedField = 1;
/*CHECK:
      ^^^^^^^^^^^^^^^ use of deprecated declaration
      ^^^^^^^^^^^^^^^ deprecatedField has been deprecated since language version '-1': This field is deprecated
*/

    var if : IDeprecated;
//CHECK:     ^^^^^^^^^^^ use of deprecated declaration
//CHECK:     ^^^^^^^^^^^ IDeprecated has been deprecated since language version '-1': This interface is deprecated

    someFunction(5);
/*CHECK:
    ^^^^^^^^^^^^ use of deprecated declaration
    ^^^^^^^^^^^^ someFunction has been deprecated since language version '-1': This function overload is deprecated
*/

    // calling this is ok
    someFunction(5.0);


    s.deprecatedExtendedFunction();
/*CHECK:
      ^^^^^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
      ^^^^^^^^^^^^^^^^^^^^^^^^^^ deprecatedExtendedFunction has been deprecated since language version '-1': This extension-provided member function is deprecated
*/

    var e : DeprecatedEnum;
//CHECK:    ^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:    ^^^^^^^^^^^^^^ DeprecatedEnum has been deprecated since language version '-1': This enum is deprecated

    var ev = DeprecatedEnum.DeprecatedValue;
//CHECK:     ^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:     ^^^^^^^^^^^^^^ DeprecatedEnum has been deprecated since language version '-1': This enum is deprecated

}
