# Initial architecture

The first package is deliberately limited to small, testable building blocks.

## PowerPCState

`PowerPCState` stores 32 64-bit general-purpose registers, the program counter, link register, count register, and initial condition/exception register fields. It is a data model only: there is no instruction decoder or execution loop yet.

The Xbox 360 Xenon processor has platform-specific behavior and multiple hardware threads. This type is not a complete representation of that processor.

## GuestMemory

`GuestMemory` provides a byte array with checked access and big-endian 32-bit helpers. It is not a complete Xbox 360 memory subsystem: there are no mapped devices, caches, virtual-memory rules, or bus timing.

## Design principles

1. Keep CPU, memory, graphics, audio, and system services separate.
2. Add behavior only with tests and documented assumptions.
3. Keep platform-specific UI out of the emulator core.
4. Never describe a placeholder as implemented hardware.

## XenonProcessor

`XenonProcessor` defines the documented three-core / six-hardware-thread
shape: three cores, two hardware-thread contexts per core. Each stable
`XenonThreadID` maps to its core and per-core thread index, and owns an
independent starter `PowerPCState`.

This is only a state/topology container. It does not implement thread
scheduling, synchronization, shared caches, exceptions, or parallel execution.


## Multi-format load preparation

`Xbox360GameFormatInspector` identifies candidate XEX2, ISO-9660, STFS and
Games on Demand directory signatures. `XEX2Header` can read the fixed header
and bounded optional-header table directly from a file without loading the
whole executable into RAM. `Xbox360LoadPlan` connects format inspection to
explicit next-step blockers so detection is not mistaken for a bootable game.

The XEX2 parser currently exposes fixed fields and selected optional headers;
it does not implement security-info validation, image decompression, PE image
mapping, imports, relocations, or kernel startup. ISO filesystem traversal,
GOD segment assembly, and STFS metadata/trust validation remain future work.


## Bounded CPU execution harness

`PowerPCExecutionEngine` repeatedly steps the existing interpreter up to a
caller-supplied instruction budget and reports why it stopped. This makes the
implemented instruction subset testable as a small program. Unsupported
instructions and memory faults stop the run; the engine is not a complete
Xenon scheduler, exception model, or game execution environment.
