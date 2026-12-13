include("${CMAKE_CURRENT_LIST_DIR}/../cmake/ExternalPort.cmake")
external_port_source(pugixml "${PUGIXML_SOURCE_DIR}" "${PUGIXML_URL}" "${archive_hash}" upstream_source)

set(BUILD_SHARED_LIBS ON)
set(BUILD_TESTING OFF)
add_subdirectory("${upstream_source}" upstream EXCLUDE_FROM_ALL)
external_port_install_macos_library(pugixml-shared pugixml)
install(FILES "${upstream_source}/src/pugixml.hpp" "${upstream_source}/src/pugiconfig.hpp"
    DESTINATION include)
