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
