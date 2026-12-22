// cast-to-void.slang

//TEST:SIMPLE(filecheck=CHECK): -target spirv-asm
//TEST(compute, vulkan):COMPARE_COMPUTE_EX(filecheck-buffer=BUFFER):-vk -compute -output-using-type

// An explicit cast to void, `(void)expr`, lowers to a `castToVoid` IR
// instruction. The instruction is a pure cast — it evaluates its operand and
// discards the result — but it was not classified as side-effect-free, so
// dead-code elimination left it in the module and the direct SPIR-V emitter
// aborted on it (`Unhandled local inst in spirv-emit: castToVoid`).

enum Color : int
{
    Red = 1,
    Green = 2,
    Blue = 3,
}

uniform Color c;

//TEST_INPUT:set resultBuffer = out ubuffer(data=[0 0 0 0], stride=4)
RWStructuredBuffer<int> resultBuffer;

int sideEffect(int i)
{
    resultBuffer[0] = 7;
    return i;
}

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    int x = int(c);
    (void)x;             // discarded pure cast: may be removed entirely
    (void)sideEffect(x); // side-effecting operand: must still be evaluated
    resultBuffer[1] = 1;
}

// CHECK: OpEntryPoint
// CHECK: OpStore
// BUFFER: 7
// BUFFER: 1
// BUFFER: 0
// BUFFER: 0
