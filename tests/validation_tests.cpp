#include <iostream>

#include "validation.hpp"

int main() {
    int failures = 0;

    const auto check = [&failures](bool passed, std::string_view name) {
        if (!passed) {
            std::cerr << "FAIL: " << name << '\n';
            ++failures;
        }
    };

    std::int64_t id = 0;
    check(sis::parse_student_id("1001", id) && id == 1001, "valid ID");
    check(!sis::parse_student_id("", id), "empty ID");
    check(!sis::parse_student_id("0", id), "zero ID");
    check(!sis::parse_student_id("-7", id), "negative ID");
    check(!sis::parse_student_id("1001x", id), "ID with trailing characters");
    check(!sis::parse_student_id("9223372036854775808", id), "ID overflow");

    check(sis::is_valid_email("ali@example.com"), "valid email");
    check(!sis::is_valid_email("@example.com"), "missing local part");
    check(!sis::is_valid_email("ali@"), "missing domain");
    check(!sis::is_valid_email("ali@@example.com"), "multiple at signs");
    check(!sis::is_valid_email("ali yilmaz@example.com"), "email with whitespace");

    return failures == 0 ? 0 : 1;
}
