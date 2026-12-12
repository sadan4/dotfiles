cmake_minimum_required(VERSION 3.27)

project(eis-xtest
    DESCRIPTION "Route Xwayland XTEST input to Hyprland via libei"
    VERSION 0.1
)

set(CMAKE_CXX_STANDARD 26)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(eis-xtest SHARED src/main.cpp)

find_package(PkgConfig REQUIRED)
pkg_check_modules(deps REQUIRED IMPORTED_TARGET
    hyprland
    libeis-1.0
    libdrm
    libinput
    pixman-1
    wayland-server
    xkbcommon
)
target_link_libraries(eis-xtest PRIVATE PkgConfig::deps)

install(TARGETS eis-xtest LIBRARY DESTINATION lib)
