include("${SETTINGS_FILE}")

if(PHASE STREQUAL "configure")
    file(MAKE_DIRECTORY "${BINARY_DIR}")
    # Normalize the upstream shared target (pugixml-shared) to pugixml.dll /
    # pugixml.lib / pugixml.pdb without touching upstream sources.
    set(override_file "${BINARY_DIR}/normalize-pugixml-output.cmake")
    file(WRITE "${override_file}" [=[
function(_normalize_pugixml_output_name)
    foreach(candidate IN ITEMS pugixml-shared pugixml)
        if(TARGET ${candidate})
            get_target_property(candidate_type ${candidate} TYPE)
            if(candidate_type STREQUAL "SHARED_LIBRARY")
                set_target_properties(${candidate} PROPERTIES
                    OUTPUT_NAME "pugixml"
                    RUNTIME_OUTPUT_NAME "pugixml"
                    ARCHIVE_OUTPUT_NAME "pugixml"
                    PDB_NAME "pugixml"
                    DEBUG_POSTFIX ""
                    RELEASE_POSTFIX ""
                    PREFIX ""
                    IMPORT_PREFIX "${_pugixml_import_prefix}"
                    SUFFIX ".dll"
                    WINDOWS_EXPORT_ALL_SYMBOLS ON)
            endif()
        endif()
    endforeach()
endfunction()
if(MSVC)
    set(_pugixml_import_prefix "")
else()
    set(_pugixml_import_prefix "lib")
endif()
cmake_language(DEFER CALL _normalize_pugixml_output_name)
]=])
    set(configure_args
        -G Ninja
        "-DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}"
        "-DCMAKE_INSTALL_PREFIX=${PUGIXML_INSTALL_DIR}"
        "-DCMAKE_INSTALL_LIBDIR=lib"
        "-DCMAKE_INSTALL_BINDIR=bin"
        "-DCMAKE_INSTALL_INCLUDEDIR=include"
        "-DCMAKE_PROJECT_pugixml_INCLUDE=${override_file}"
        "-DBUILD_SHARED_LIBS=ON"
        "-DPUGIXML_BUILD_TESTS=OFF"
        "-DPUGIXML_INSTALL=ON")
    foreach(name IN ITEMS CMAKE_C_COMPILER CMAKE_CXX_COMPILER CMAKE_RC_COMPILER CMAKE_MAKE_PROGRAM)
        if(${name})
            list(APPEND configure_args "-D${name}=${${name}}")
        endif()
    endforeach()
    if(MSVC)
        if(CMAKE_BUILD_TYPE STREQUAL "Debug")
            list(APPEND configure_args "-DCMAKE_CXX_FLAGS_DEBUG=/MDd /Zi /Ob0 /Od /RTC1")
            list(APPEND configure_args "-DCMAKE_SHARED_LINKER_FLAGS_DEBUG=/DEBUG")
        else()
            list(APPEND configure_args "-DCMAKE_CXX_FLAGS_RELEASE=/MD /O2 /Ob2 /DNDEBUG")
        endif()
    endif()
    execute_process(
        COMMAND "${CMAKE_COMMAND}" -S "${SOURCE_DIR}" -B "${BINARY_DIR}" ${configure_args}
        RESULT_VARIABLE result)
    if(NOT result EQUAL 0)
        message(FATAL_ERROR "pugixml configure failed with exit code ${result}")
    endif()
elseif(PHASE STREQUAL "build")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" --build "${BINARY_DIR}" --parallel "${PUGIXML_JOBS}"
        RESULT_VARIABLE result)
    if(NOT result EQUAL 0)
        message(FATAL_ERROR "pugixml build failed with exit code ${result}")
    endif()
elseif(PHASE STREQUAL "install")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" --install "${BINARY_DIR}"
        RESULT_VARIABLE result)
    if(NOT result EQUAL 0)
        message(FATAL_ERROR "pugixml install failed with exit code ${result}")
    endif()
    if(MSVC AND EXISTS "${BINARY_DIR}/pugixml.pdb")
        file(COPY_FILE "${BINARY_DIR}/pugixml.pdb" "${PUGIXML_INSTALL_DIR}/bin/pugixml.pdb")
    endif()
else()
    message(FATAL_ERROR "Unknown PHASE: ${PHASE}")
endif()
