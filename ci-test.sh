#!/bin/bash
set -xe

PYTHON=python3
if [ "$CIBUILDWHEEL_BUILD_IDENTIFIER" = "macosx_x86_64" ]; then
    PYTHON="arch -x86_64 python3"
fi

# Make sure the module works and that the version strings match
# cibuildwheel will install the wheel automatically
if [ "${INTERFACE64}" != "1" ]; then
  config_str=$($PYTHON -m sdsge_openblas)
else
  config_str=$($PYTHON -m scipy_openblas64)
fi
version=$($PYTHON -m pip list | grep sdsge-openblas | sed 's/.*[[:space:]]//')
if [[ "$config_str" != *"$version"* ]]; then
    echo "config_str version does not match the pyproject.toml"
    exit -1
fi



$PYTHON -m pip install pkgconf
$PYTHON -m pkgconf sdsge-openblas --cflags

# Check that the installed wheel carries no Fortran runtime.
source tools/gfortran_compat.sh

if [ "${INTERFACE64}" != "1" ]; then
    pkgdir=$($PYTHON -c "import sdsge_openblas as m, pathlib; print(pathlib.Path(m.__file__).parent)")
else
    pkgdir=$($PYTHON -c "import scipy_openblas64 as m, pathlib; print(pathlib.Path(m.__file__).parent)")
fi
echo "checking installed package $pkgdir"

openblas_lib=$(ls "$pkgdir"/lib/libsdsgeob_openblas*.so "$pkgdir"/lib/libsdsgeob_openblas*.dylib 2>/dev/null | head -1 || true)
if [ -z "$openblas_lib" ]; then
    echo "FAIL: no OpenBLAS library found under $pkgdir/lib"
    exit 1
fi

# The library needs no Fortran runtime, so the wheel must not ship one.
found=$(find "$pkgdir" \( -name 'libgfortran*' -o -name 'libquadmath*' \) -print)
if [ -n "$found" ]; then
    echo "FAIL: the wheel still bundles the Fortran runtime:"
    echo "$found"
    exit 1
fi
assert_no_fortran_runtime "$openblas_lib"

# Every exported symbol carries the prefix, so none can interpose on another
# OpenBLAS in the same process.
if [[ "$openblas_lib" == *.so ]]; then
    unprefixed=$(nm -D --defined-only "$openblas_lib" | awk '$3 !~ /^sdsgeob_/ {print $3}')
    if [ -n "$unprefixed" ]; then
        echo "FAIL: $openblas_lib exports $(echo "$unprefixed" | wc -l) unprefixed symbols:"
        echo "$unprefixed" | head -20
        exit 1
    fi
fi
