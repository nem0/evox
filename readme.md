# Evox

Evox is a small, statically typed scripting language, made for Lumix Engine.

> Evox is at an early prototype stage. Anything can change.

* **Simple** - easy to learn, with a simple and fast compiler
* **Efficient** - no unnecessary allocations, fast runtime
* **Safe** - as safe as possible without giving up the first two goals

```cpp
import "std:io" as io

struct Player {
	hp : i32;
	height : f32;
}

fn damage(player : Player, amount : i32) : Player {
	return { player.hp - amount, player.height };
}

fn main() : void {
	var player = Player { 100, 1.8 };
	var i = 0;
	while i < 3 {
		player = damage(player, 10);
		i += 1;
	}
	if player.hp == 70 {
		io.print("ouch");
	}
}
```

## Features

* The compiler is written in Evox and builds itself
* Runs scripts on a bytecode interpreter with an x64 JIT
* Builds native x64 executables and object files without a C compiler or Windows SDK
* Also emits C99 and WebAssembly
* Coroutines, compile-time execution, templates and reflection
* C API for embedding in a host application
* Language server, formatter and VS Code extension
* Debug info for native debuggers

## Getting started

A prebuilt compiler for Windows x64 is in `bin`.

```bat
bin\evoxc.exe run script.evox       compile and run in memory
bin\evoxc.exe build app.evox        build app.exe
bin\evoxc.exe check script.evox     report compile errors
bin\evoxc.exe fmt script.evox       print the formatted source
```

See [Command line](reference.md#command-line) for all options.

## Using Evox as a scripting language

A host application compiles scripts and runs them through the C API in [evox.h](evox.h). Scripts declare the functions they need from the host with `extern fn`, and the host supplies them.

### 1. Add Evox to your project

`evox_bootstrap.c` is the whole Evox library (compiler, interpreter and JIT) as a single C file. Copy it into your project together with `evox.h` and `api.h`, compile it with your C compiler and link with `user32.lib`. For example, with MSVC:

```bat
cl host.cpp evox_bootstrap.c user32.lib
```

It is generated from `src`, so regenerate it after changing the compiler sources:

```bat
bin\evoxc.exe build --kind c --import-dir src -o evox_bootstrap.c src\lib.evox
```

This was tested on Windows x64 with MSVC 2022.

### 2. Run a script

```cpp
#include <stdio.h>
#include <string.h>
#include "evox.h"

static void print(void*, ex_string_view msg) {
	printf("%.*s\n", (int)msg.length, msg.begin);
}

// the function the script calls
static void host_log(ex_runtime*, ex_call_frame frame) {
	EX_ARG(frame, i32, value);
	printf("script says %d\n", value);
}

// binds `extern fn` declarations of the script to native functions
static ex_native_fn resolve(ex_runtime*, ex_native_function_desc desc, void*) {
	if (desc.name.length == 8 && memcmp(desc.name.begin, "host_log", 8) == 0) return &host_log;
	return nullptr;
}

static ex_string_view view(const char* str) {
	return { str, (i64)strlen(str) };
}

int main() {
	const char* source =
		"extern fn host_log(value : i32) : void;\n"
		"fn main() : void { host_log(42); }\n";

	ex_host host = {};
	ex_default_arena_create(&host.arena);
	host.print = &print;
	host.native_resolver = &resolve;

	ex_module* module = ex_module_create(&host);
	ex_bytecode* bytecode = nullptr;
	if (ex_module_compile(module, view(source), view("main.evox"), nullptr, nullptr) == EX_RESULT_OK) {
		bytecode = ex_bytecode_compile(module, &host, nullptr);
	}
	ex_runtime* runtime = bytecode ? ex_runtime_create(bytecode, &host, nullptr) : nullptr;
	ex_task* task = runtime ? ex_task_create(runtime) : nullptr;
	const bool ok = task && ex_call(task, view("main"), nullptr, 0) == EX_CALL_RESULT_OK;

	if (task) ex_task_destroy(task);
	if (runtime) ex_runtime_destroy(runtime);
	if (bytecode) ex_bytecode_destroy(bytecode);
	ex_module_destroy(module);
	ex_default_arena_destroy(&host.arena);
	return ok ? 0 : 1;
}
```

It prints `script says 42`.

### Beyond the example

* **Imports** - pass an import resolver to `ex_module_compile` to load the files a script imports.
* **Precompiled scripts** - `ex_bytecode_save` and `ex_bytecode_load` let you ship bytecode instead of source.
* **Coroutines** - when a script yields, `ex_call` returns `EX_CALL_RESULT_SUSPENDED`; continue it with `ex_task_resume`.
* **Memory** - set `host.allocator` to control runtime allocations.
* **Debugging** - the `ex_debug_*` functions provide breakpoints, stepping and variable inspection.

See [Runtime model](reference.md#runtime-model) and the comments in [evox.h](evox.h).

## Building the compiler

```bat
build.bat              replace bin\evoxc.exe with a compiler built from src
build.bat bootstrap    build the library object, leave bin\evoxc.exe alone
build.bat tests        build build\tests.exe
```

`bin\evoxc.exe` is committed because a fresh checkout builds with it. The compiler sources therefore can't use a new language feature until that binary supports it: add the feature, build, then use it.

## VS Code extension

```bat
cd editors\vscode
npm install
code --extensionDevelopmentPath=%CD% ..\..
```

Set `evox.compilerPath` to the full path of `bin\evoxc.exe`. See the [extension readme](editors/vscode/README.md) for its other settings.

## Repository layout

| Path | Contents |
| --- | --- |
| `bin` | Prebuilt compiler and the RAD linker |
| `src` | Compiler, interpreter, JIT and language server |
| `std` | Standard library |
| `tests` | Tests |
| `samples` | [WinAPI](samples/winapi/README.md), [DirectX 12](samples/dx12/README.md) and [Vulkan](samples/vulkan/README.md) examples |
| `editors/vscode` | VS Code extension |
| `wasm` | WebAssembly host for Node and browsers |
| `benchmarks` | Benchmarks against C, Lua and Node.js |
| `evox.h`, `api.h` | C API |
| `evox_bootstrap.c` | The library as a single generated C file |

## Documentation

* [Language reference](reference.md)
* [Benchmark results](benchmarks/results.md)

## Third-party

`bin\radlink.exe` is the RAD linker, distributed under [its own license](bin/radlink_LICENSE).

## License

Evox is released under the [MIT License](LICENSE).
