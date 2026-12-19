macro( build_libmpeg2 )

include( CheckCCompilerFlag )

find_program( LIBTOOLIZE_EXECUTABLE
    NAMES glibtoolize libtoolize
    REQUIRED )

if( CMAKE_CROSSCOMPILING )
    string( REGEX MATCH "([-A-Za-z0-9\\._]+)-(gcc|cc)$" RESULT ${CMAKE_C_COMPILER} )
    string( REGEX REPLACE "-(gcc|cc)$" "" RESULT ${RESULT} )
    set( CONFIGURE_ARGS "--host=${RESULT}" )
endif()

check_c_compiler_flag(
    "-Wdeprecated-non-prototype"
    HAVE_DEPRECATED_NON_PROTOTYPE
)

set( LIBMPEG2_CFLAGS "-std=gnu89" )

if( HAVE_DEPRECATED_NON_PROTOTYPE )
    string( APPEND LIBMPEG2_CFLAGS " -Wno-deprecated-non-prototype" )
endif()

# Apply the Win64 GCC ABI correction to the bundled pristine archive.
set(LIBMPEG2_PATCH_STEP)
if(WIN32 AND CMAKE_SIZEOF_VOID_P EQUAL 8 AND CMAKE_C_COMPILER_ID STREQUAL "GNU")
    find_program(LIBMPEG2_PATCH_EXECUTABLE NAMES patch REQUIRED)
    set(LIBMPEG2_PATCH_STEP PATCH_COMMAND ${LIBMPEG2_PATCH_EXECUTABLE}
        -p1 -i "${CMAKE_CURRENT_SOURCE_DIR}/3rdparty/libmpeg2/windows-x64-sse2.patch")
endif()

externalproject_add( libmpeg2
	PREFIX ${CMAKE_CURRENT_BINARY_DIR}/3rdparty
	URL ../../../src/3rdparty/libmpeg2/libmpeg2-master.tgz
	URL_HASH SHA256=5cbf94a93995b485ffe0040bf3221264c2dfe836d316d24c33b58fe808d985b5

	${LIBMPEG2_PATCH_STEP}
	CONFIGURE_COMMAND
		<SOURCE_DIR>/configure
		${CONFIGURE_ARGS}
		--quiet
		--prefix=${CMAKE_CURRENT_BINARY_DIR}/3rdparty
		--disable-shared
		--enable-static
		--disable-sdl

	BUILD_IN_SOURCE 1
	BUILD_COMMAND make V=0 CFLAGS=${LIBMPEG2_CFLAGS}
	INSTALL_DIR ${CMAKE_CURRENT_BINARY_DIR}/3rdparty
	INSTALL_COMMAND make LIBTOOLFLAGS=--silent install
	${DOWNLOAD_ARGS}
)

ExternalProject_Add_Step( libmpeg2 bootstrap
	COMMAND ${LIBTOOLIZE_EXECUTABLE} --copy --force
	COMMAND autoreconf -f -i
	WORKING_DIRECTORY <SOURCE_DIR>
	DEPENDEES download
	DEPENDERS configure
)

set( MPEG2_INCLUDE_DIRS ${CMAKE_CURRENT_BINARY_DIR}/3rdparty/include/mpeg2dec )
set( MPEG2_LIBRARIES ${CMAKE_CURRENT_BINARY_DIR}/3rdparty/lib/libmpeg2.a )
set( MPEG2_FOUND ON )

endmacro( build_libmpeg2 )
