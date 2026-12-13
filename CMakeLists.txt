cmake_minimum_required(VERSION 3.24)
project(pugixml_external LANGUAGES C CXX)
include(ExternalProject)
include(ProcessorCount)

if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "pugixml configuration" FORCE)
endif()
if(NOT CMAKE_BUILD_TYPE MATCHES "^(Debug|Release|RelWithDebInfo|MinSizeRel)$")
    message(FATAL_ERROR "Unsupported CMAKE_BUILD_TYPE: ${CMAKE_BUILD_TYPE}")
endif()

set(PUGIXML_VERSION "1.15" CACHE STRING "Pinned pugixml release")
set(PUGIXML_SHA256 "" CACHE STRING "SHA256 for a custom release")
set(PUGIXML_URL "" CACHE STRING "Optional archive URL or local file")
set(PUGIXML_SOURCE_DIR "" CACHE PATH "Optional existing unmodified sources")
set(PUGIXML_INSTALL_DIR "${CMAKE_CURRENT_BINARY_DIR}/install" CACHE PATH "Installed pugixml SDK")

ProcessorCount(default_jobs)
if(NOT default_jobs)
    set(default_jobs 4)
endif()
set(PUGIXML_JOBS "${default_jobs}" CACHE STRING "Parallel build jobs")
if(NOT PUGIXML_JOBS MATCHES "^[1-9][0-9]*$")
    message(FATAL_ERROR "PUGIXML_JOBS must be positive")
endif()

get_filename_component(PUGIXML_INSTALL_DIR "${PUGIXML_INSTALL_DIR}" ABSOLUTE)

set(hash_1.15 b39647064d9e28297a34278bfb897092bf33b7c487906ddfc094c9e8868bddcb)
if(PUGIXML_SHA256)
    set(archive_hash "${PUGIXML_SHA256}")
else()
    set(archive_hash "${hash_${PUGIXML_VERSION}}")
endif()
if(NOT archive_hash AND NOT PUGIXML_SOURCE_DIR)
    message(FATAL_ERROR "Supply PUGIXML_SHA256 for unlisted releases")
endif()

get_filename_component(default_external_root
    "${CMAKE_CURRENT_SOURCE_DIR}/../../../../operating_system/external_build" ABSOLUTE)
set(EXTERNAL_BUILD_ROOT "${default_external_root}" CACHE PATH "Shared external_build root")
get_filename_component(EXTERNAL_BUILD_ROOT "${EXTERNAL_BUILD_ROOT}" ABSOLUTE)

if(NOT PUGIXML_URL)
    set(PUGIXML_URL "https://github.com/zeux/pugixml/archive/v${PUGIXML_VERSION}.tar.gz")
endif()

if(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
    include(macos.cmake)
    return()
endif()

if(NOT WIN32 OR CMAKE_CONFIGURATION_TYPES)
    message(FATAL_ERROR "Use Windows with a single-configuration generator (Ninja) and separate Debug/Release directories")
endif()
option(__REACTOS__ "Target Windows XP/ReactOS" OFF)
if(__REACTOS__)
    if(NOT MINGW OR NOT CMAKE_SIZEOF_VOID_P EQUAL 4)
        message(FATAL_ERROR "XP requires 32-bit MinGW targeting MSVCRT, without UCRT")
    endif()
    include(CheckCSourceCompiles)
    check_c_source_compiles("#include <_mingw.h>\n#ifdef _UCRT\n#error UCRT is unavailable on XP\n#endif\nint main(void) { return 0; }" PUGIXML_XP_MSVCRT_TOOLCHAIN)
    if(NOT PUGIXML_XP_MSVCRT_TOOLCHAIN)
        message(FATAL_ERROR "The XP toolchain must use MSVCRT, not UCRT")
    endif()
    set(profile xp)
else()
    if(NOT MSVC AND NOT MINGW)
        message(FATAL_ERROR "Supported Windows compilers: MSVC and MinGW")
    endif()
    set(profile windows)
endif()

if(CMAKE_CXX_COMPILER_ARCHITECTURE_ID STREQUAL "ARM64")
    set(target_arch arm64)
elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(target_arch x64)
else()
    set(target_arch Win32)
endif()

if(MSVC)
    set(toolchain_name msvc)
else()
    set(toolchain_name mingw)
endif()

set(build_root "${EXTERNAL_BUILD_ROOT}/.build/pugixml/${toolchain_name}/${target_arch}/${CMAKE_BUILD_TYPE}")
set(settings "${CMAKE_CURRENT_BINARY_DIR}/pugixml-settings.cmake")
set(settings_content "# Generated pugixml settings\n")
foreach(name IN ITEMS CMAKE_C_COMPILER CMAKE_CXX_COMPILER CMAKE_RC_COMPILER CMAKE_MAKE_PROGRAM
        CMAKE_SIZEOF_VOID_P CMAKE_CXX_COMPILER_ARCHITECTURE_ID CMAKE_BUILD_TYPE
        MSVC MINGW __REACTOS__ PUGIXML_VERSION PUGIXML_INSTALL_DIR PUGIXML_JOBS)
    string(APPEND settings_content "set(${name} [==[${${name}}]==])\n")
endforeach()
file(CONFIGURE OUTPUT "${settings}" CONTENT "${settings_content}" @ONLY)

if(PUGIXML_SOURCE_DIR)
    if(NOT EXISTS "${PUGIXML_SOURCE_DIR}/CMakeLists.txt" OR NOT EXISTS "${PUGIXML_SOURCE_DIR}/src/pugixml.hpp")
        message(FATAL_ERROR "PUGIXML_SOURCE_DIR must contain pugixml sources")
    endif()
    set(source_arguments SOURCE_DIR "${PUGIXML_SOURCE_DIR}" DOWNLOAD_COMMAND "")
else()
    set(source_arguments
        SOURCE_DIR "${EXTERNAL_BUILD_ROOT}/pugixml"
        DOWNLOAD_DIR "${EXTERNAL_BUILD_ROOT}/.downloads/pugixml"
        DOWNLOAD_NAME "pugixml-${PUGIXML_VERSION}.tar.gz"
        URL "${PUGIXML_URL}"
        URL_HASH "SHA256=${archive_hash}"
        DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
endif()

file(MAKE_DIRECTORY "${PUGIXML_INSTALL_DIR}/include")
if(MSVC)
    set(implib "${PUGIXML_INSTALL_DIR}/lib/pugixml.lib")
else()
    set(implib "${PUGIXML_INSTALL_DIR}/lib/libpugixml.dll.a")
endif()
set(dll "${PUGIXML_INSTALL_DIR}/bin/pugixml.dll")

add_library(pugixml SHARED IMPORTED GLOBAL)
set_target_properties(pugixml PROPERTIES
    IMPORTED_IMPLIB "${implib}"
    IMPORTED_LOCATION "${dll}"
    INTERFACE_INCLUDE_DIRECTORIES "${PUGIXML_INSTALL_DIR}/include"
    IMPORTED_NO_SYSTEM TRUE)
add_library(pugixml::pugixml ALIAS pugixml)

ExternalProject_Add(pugixml_build ${source_arguments}
    PREFIX "${build_root}"
    BINARY_DIR "${build_root}/build"
    CONFIGURE_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}"
        "-DSOURCE_DIR=<SOURCE_DIR>" "-DBINARY_DIR=<BINARY_DIR>" -DPHASE=configure
        -P "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake"
    BUILD_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}"
        "-DBINARY_DIR=<BINARY_DIR>" -DPHASE=build
        -P "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake"
    INSTALL_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}"
        "-DBINARY_DIR=<BINARY_DIR>" -DPHASE=install
        -P "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake"
    BUILD_BYPRODUCTS "${implib}" "${dll}"
    LOG_DOWNLOAD ON LOG_CONFIGURE ON LOG_BUILD ON LOG_INSTALL ON LOG_OUTPUT_ON_FAILURE ON)

ExternalProject_Add_StepDependencies(pugixml_build configure "${settings}"
    "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake")

if(DEFINED EXTERNAL_BUILD_HEADER_STORAGE_ROOT)
    set(storage_root "${EXTERNAL_BUILD_HEADER_STORAGE_ROOT}")
else()
    get_filename_component(storage_root
        "${CMAKE_CURRENT_SOURCE_DIR}/../../../../operating_system/storage-windows" ABSOLUTE)
endif()

ExternalProject_Add_Step(pugixml_build stage_outputs
    COMMAND "${CMAKE_COMMAND}"
        "-DSDK_DIR=${PUGIXML_INSTALL_DIR}"
        "-DSTORAGE_PROFILE_DIR=${storage_root}/${target_arch}/${CMAKE_BUILD_TYPE}"
        "-DMSVC=${MSVC}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/stage-outputs.cmake"
    DEPENDEES install
    ALWAYS TRUE
    COMMENT "Staging pugixml outputs into ${storage_root}/${target_arch}/${CMAKE_BUILD_TYPE}")

add_dependencies(pugixml pugixml_build)
message(STATUS "pugixml ${PUGIXML_VERSION}: ${profile}, ${target_arch}, ${CMAKE_BUILD_TYPE}, install=${PUGIXML_INSTALL_DIR}")
