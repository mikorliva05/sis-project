#pragma once

#include <charconv>
#include <cstdint>
#include <string_view>
#include <system_error>

namespace sis {

inline bool parse_student_id(std::string_view text, std::int64_t& id) {
    if (text.empty()) {
        return false;
    }

    const char* end = text.data() + text.size();
    std::int64_t parsed_id = 0;
    const auto result = std::from_chars(text.data(), end, parsed_id);

    if (result.ec != std::errc{} || result.ptr != end || parsed_id <= 0) {
        return false;
    }

    id = parsed_id;
    return true;
}

inline bool is_valid_email(std::string_view email) {
    const auto at = email.find('@');
    return at != std::string_view::npos
        && at > 0
        && at + 1 < email.size()
        && email.find('@', at + 1) == std::string_view::npos
        && email.find_first_of(" \t\r\n") == std::string_view::npos;
}

}  // namespace sis
