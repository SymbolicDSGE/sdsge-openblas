# sdsge-openblas

OpenBLAS, LAPACK included, packaged as a wheel for the native kernels of [SymbolicDSGE](https://github.com/SymbolicDSGE/SymbolicDSGE).

This repository is a fork of [MacPython/openblas-libs](https://github.com/MacPython/openblas-libs), the build behind the `scipy-openblas` wheels.
It changes the build configuration and the names the wheel ships under. OpenBLAS itself is built from the commit upstream pins in `openblas_commit.txt`.

> [!WARNING]
> These wheels exist for SymbolicDSGE. Symbol names and the small Python API carry no compatibility guarantee for other projects.
> If you use them anyway, pin an exact version.

## Differences from scipy-openblas

|                   | `scipy-openblas32`                   | `sdsge-openblas`                                  |
|:------------------|:-------------------------------------|:--------------------------------------------------|
| Threading         | Internal thread pool                 | Serial (`USE_THREAD=0`), safe to call concurrently (`USE_LOCKING=1`) |
| Symbol prefix     | `scipy_`                             | `sdsgeob_`                                        |
| Library           | `libscipy_openblas`                  | `libsdsgeob_openblas`                             |
| Import package    | `scipy_openblas32`                   | `sdsge_openblas`                                  |
| pkg-config        | `scipy-openblas`                     | `sdsge-openblas`                                  |
| Integer interface | 32-bit (a separate 64-bit wheel exists) | 32-bit only                                    |
| Platforms         | Linux, macOS, Windows, Android, several architectures | manylinux x86_64 and aarch64, macOS arm64, Windows x86_64 |

SymbolicDSGE calls BLAS and LAPACK from inside its own OpenMP regions.
A serial library leaves all parallelism to the caller, and no environment variable or runtime API can change its thread count.

## Usage

### Build time

```python
import sdsge_openblas

sdsge_openblas.get_include_dir()   # headers
sdsge_openblas.get_lib_dir()       # shared library
sdsge_openblas.get_library()       # link name
sdsge_openblas.get_pkg_config()    # pkg-config file contents
```

The pkg-config `Cflags` define `BLAS_SYMBOL_PREFIX=sdsgeob_` for code that spells the prefixed symbol names through that macro.

### Runtime

Importing `sdsge_openblas` loads the library and makes its symbols available to extensions that link against it.
`python -m sdsge_openblas` prints the build configuration, which reads `USE_LOCKING` and `SINGLE_THREADED` for these wheels.

## Branches

- `main` mirrors `MacPython/openblas-libs` and carries no changes of its own.
- `sdsge` holds the changes above and is the branch wheels are built and published from. It is rebased onto `main` when upstream moves.

The upstream workflows are disabled in this repository. CI runs from the `sdsge-*` workflows.

## Build

The build follows upstream.
OpenBLAS is compiled by `tools/build_steps.sh` (Linux in a manylinux container, macOS directly) or `tools/build_steps_win.bat` (Windows), and `tools/build_prepare_wheel.sh` packages the result.
The compiler runtime routines OpenBLAS needs are linked in statically, and each wheel ships a single shared library.

To publish, push an annotated tag at the head of `sdsge` and run the `Publish sdsge wheels` workflow with the `pypi` environment.

## License

`LICENSE.txt` is upstream's BSD-2-Clause license for the build scripts.
The wheels append the notices for OpenBLAS, LAPACK, and the compiler runtime from `tools/LICENSE_posix.txt` or `tools/LICENSE_win_flang.txt`.
