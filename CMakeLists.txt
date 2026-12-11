cmake_minimum_required(VERSION 3.21)

project(theforgottenserver VERSION 0.4 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
	set(CMAKE_BUILD_TYPE RelWithDebInfo CACHE STRING "Build type" FORCE)
endif()

option(TFS_MYSQL "MySQL/MariaDB support" ON)
option(TFS_SQLITE "SQLite support" ON)
option(TFS_SERVER_DIAG "Server diagnostics (/serverdiag)" ON)
option(TFS_LOGIN_SERVER "Login server mode" OFF)
option(TFS_ROOT_PERMISSION "Allow running as root" OFF)
option(TFS_DEBUG "Debug output (__DEBUG_*__ flags)" OFF)
option(TFS_PCH "Precompiled header" ON)

if(NOT (TFS_MYSQL OR TFS_SQLITE))
	message(FATAL_ERROR "Enable TFS_MYSQL, TFS_SQLITE or both.")
endif()

# The static vcpkg triplets also link the C++ runtime statically: the exe needs no DLLs
if(MSVC AND VCPKG_TARGET_TRIPLET MATCHES "-static(-release)?$")
	set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

file(GLOB TFS_SOURCES CONFIGURE_DEPENDS src/*.cpp src/*.h)
if(NOT TFS_MYSQL)
	list(REMOVE_ITEM TFS_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/src/databasemysql.cpp)
endif()
if(NOT TFS_SQLITE)
	list(REMOVE_ITEM TFS_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/src/databasesqlite.cpp)
endif()

if(WIN32)
	add_executable(theforgottenserver ${TFS_SOURCES} src/windows/theforgottenserver.rc)
else()
	add_executable(theforgottenserver ${TFS_SOURCES})
endif()

if(TFS_PCH)
	target_precompile_headers(theforgottenserver PRIVATE src/otpch.h)
endif()

target_compile_definitions(theforgottenserver PRIVATE
	$<$<BOOL:${TFS_MYSQL}>:__USE_MYSQL__>
	$<$<BOOL:${TFS_SQLITE}>:__USE_SQLITE__>
	$<$<BOOL:${TFS_SERVER_DIAG}>:__ENABLE_SERVER_DIAGNOSTIC__>
	$<$<BOOL:${TFS_LOGIN_SERVER}>:__LOGIN_SERVER__>
	$<$<BOOL:${TFS_ROOT_PERMISSION}>:__ROOT_PERMISSION__>
)
if(TFS_DEBUG)
	target_compile_definitions(theforgottenserver PRIVATE
		__DEBUG__ __DEBUG_MOVESYS__ __DEBUG_CHAT__ __DEBUG_EXCEPTION_REPORT__ __DEBUG_HOUSES__
		__DEBUG_LUASCRIPTS__ __DEBUG_MAILBOX__ __DEBUG_NET__ __DEBUG_NET_DETAIL__ __DEBUG_RAID__
		__DEBUG_SCHEDULER__ __DEBUG_SPAWN__ __SQL_QUERY_DEBUG__)
endif()

if(MSVC)
	target_compile_options(theforgottenserver PRIVATE /MP /bigobj /W3)
	target_compile_definitions(theforgottenserver PRIVATE _CRT_SECURE_NO_WARNINGS _WINSOCK_DEPRECATED_NO_WARNINGS)
	# Visual Studio runs the server from the repository root, where config.lua and data/ are
	set_target_properties(theforgottenserver PROPERTIES VS_DEBUGGER_WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}")
	set_property(DIRECTORY PROPERTY VS_STARTUP_PROJECT theforgottenserver)
else()
	target_compile_options(theforgottenserver PRIVATE -Wall)
	target_compile_definitions(theforgottenserver PRIVATE _THREAD_SAFE _REENTRANT)
endif()

find_package(Threads REQUIRED)
find_package(Boost 1.70 CONFIG REQUIRED COMPONENTS filesystem thread)
find_package(LibXml2 REQUIRED)
find_package(OpenSSL REQUIRED)
find_package(ZLIB REQUIRED)

find_path(GMP_INCLUDE_DIR NAMES gmp.h REQUIRED)
find_library(GMP_LIBRARY NAMES gmp libgmp REQUIRED)

find_path(LUAJIT_INCLUDE_DIR NAMES luajit.h PATH_SUFFIXES luajit-2.1 luajit REQUIRED)
find_library(LUAJIT_LIBRARY NAMES luajit-5.1 lua51 luajit REQUIRED)

target_include_directories(theforgottenserver SYSTEM PRIVATE ${GMP_INCLUDE_DIR} ${LUAJIT_INCLUDE_DIR})
target_link_libraries(theforgottenserver PRIVATE
	Threads::Threads Boost::headers Boost::filesystem Boost::thread
	LibXml2::LibXml2 OpenSSL::Crypto ZLIB::ZLIB ${GMP_LIBRARY} ${LUAJIT_LIBRARY})

if(TFS_MYSQL)
	# vcpkg's package also brings the system libraries of the static mariadb client
	find_package(unofficial-libmariadb CONFIG QUIET)
	if(TARGET unofficial::libmariadb)
		target_link_libraries(theforgottenserver PRIVATE unofficial::libmariadb)
	else()
		find_path(MYSQL_INCLUDE_DIR NAMES mysql/mysql.h REQUIRED)
		find_library(MYSQL_LIBRARY NAMES mariadb libmariadb mysqlclient REQUIRED)
		target_include_directories(theforgottenserver SYSTEM PRIVATE ${MYSQL_INCLUDE_DIR})
		target_link_libraries(theforgottenserver PRIVATE ${MYSQL_LIBRARY})
	endif()
endif()
if(TFS_SQLITE)
	find_package(SQLite3 REQUIRED)
	if(TARGET SQLite3::SQLite3)
		target_link_libraries(theforgottenserver PRIVATE SQLite3::SQLite3)
	else()
		target_link_libraries(theforgottenserver PRIVATE SQLite::SQLite3)
	endif()
endif()
if(WIN32)
	target_link_libraries(theforgottenserver PRIVATE ws2_32 mswsock)
endif()

# config.lua is ignored by git; start it from config.lua.dist without ever overwriting it
set(TFS_CONFIG "${CMAKE_CURRENT_SOURCE_DIR}/config.lua")
if(NOT EXISTS "${TFS_CONFIG}")
	file(COPY_FILE "${TFS_CONFIG}.dist" "${TFS_CONFIG}")
	message(STATUS "Created config.lua from config.lua.dist")
endif()
