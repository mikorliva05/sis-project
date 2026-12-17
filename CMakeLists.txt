cmake_minimum_required(VERSION 3.16)
project(sis LANGUAGES CXX)

find_package(PkgConfig REQUIRED)
pkg_check_modules(PQXX REQUIRED IMPORTED_TARGET libpqxx)

add_executable(sis src/main.cpp)
target_compile_features(sis PRIVATE cxx_std_17)
target_link_libraries(sis PRIVATE PkgConfig::PQXX)
target_include_directories(sis PRIVATE include)

include(CTest)

if(BUILD_TESTING)
    add_executable(validation_tests tests/validation_tests.cpp)
    target_compile_features(validation_tests PRIVATE cxx_std_17)
    target_include_directories(validation_tests PRIVATE include)
    add_test(NAME input_validation COMMAND validation_tests)
endif()
