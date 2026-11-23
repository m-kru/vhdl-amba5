[![Tests](https://github.com/m-kru/vhdl-amba5/actions/workflows/apb-nvc-tests.yml/badge.svg?branch=master)](https://github.com/m-kru/vhdl-amba5/actions?query=master)
[![Tests](https://github.com/m-kru/vhdl-amba5/actions/workflows/apb-ghdl-tests.yml/badge.svg?branch=master)](https://github.com/m-kru/vhdl-amba5/actions?query=master)

[![Tests](https://github.com/m-kru/vhdl-amba5/actions/workflows/axi-stream-nvc-tests.yml/badge.svg?branch=master)](https://github.com/m-kru/vhdl-amba5/actions?query=master)
[![Tests](https://github.com/m-kru/vhdl-amba5/actions/workflows/axi-stream-ghdl-tests.yml/badge.svg?branch=master)](https://github.com/m-kru/vhdl-amba5/actions?query=master)

# vhdl-amba5

Library with VHDL cores implementing Advanced Microcontroller Bus Architecture 5 (AMBA5) specifications such as APB, AHB, and AXI.
Currently supported standards are APB and AXI-Stream.
All VHDL files are compatible with VHDL-2008.
The shared data and fixed-string packages come from [vhdl-types](https://github.com/m-kru/vhdl-types).
All the code simulates correctly with ghdl, nvc, questa and xsim simulators.

The internal build system is [HBS](https://github.com/m-kru/hbs).
For a standalone checkout, clone the dependency from the root of this repository so HBS can discover it.

```sh
git clone --branch master https://github.com/m-kru/vhdl-types.git
hbs test
```

For other build systems, compile the required vhdl-types packages (`data.vhd` and `fstring.vhd`) into the `types` library before compiling the AMBA5 sources that use them.
