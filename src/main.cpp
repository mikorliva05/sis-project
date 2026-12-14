#include <exception>
#include <iostream>
#include <string_view>
#include <system_error>

#include <pqxx/pqxx>

#include <charconv>
#include <cstdint>
#include <string>
#include <unordered_map>

int main(int argc, char* argv[]) {
    const std::string_view command = argc > 1 ? argv[1] : "";
    const bool add = command == "add";
    const bool update = command == "update";
    const bool remove = command == "delete";

    if (!((command == "db-check" || command == "list") && argc == 2)
        && !(add && argc == 12)
        && !(update && argc >= 6 && argc <= 12 && argc % 2 == 0)
        && !(remove && argc == 4)) {
        std::cerr << "Usage:\n"
                  << "  sis db-check\n"
                  << "  sis list\n"
                  << "  sis add --id ID --name NAME --surname SURNAME "
                     "--dept DEPARTMENT --email EMAIL\n"
                  << "  sis update --id ID [--name NAME] [--surname SURNAME] "
                     "[--dept DEPARTMENT] [--email EMAIL]\n"
                  << "  sis delete --id ID\n";
        return 2;
    }

    std::unordered_map<std::string, std::string> fields;
    std::int64_t id = 0;

    if (add || update || remove) {
        for (int i = 2; i < argc; i += 2) {
            const std::string_view flag = argv[i];
            const bool student_field = flag == "--name" || flag == "--surname"
                || flag == "--dept" || flag == "--email";

            if (flag != "--id" && (remove || !student_field)) {
                std::cerr << "Unknown option: " << flag << '\n';
                return 2;
            }

            const std::string value = argv[i + 1];
            if (value.find_first_not_of(" \t\r\n") == std::string::npos
                || !fields.emplace(std::string{flag}, value).second) {
                std::cerr << "Empty or repeated option: " << flag << '\n';
                return 2;
            }
        }

        const auto id_option = fields.find("--id");
        if (id_option == fields.end()) {
            std::cerr << "Missing required option: --id\n";
            return 2;
        }

        const auto& id_text = id_option->second;
        const char* end = id_text.data() + id_text.size();
        const auto parsed = std::from_chars(id_text.data(), end, id);
        if (parsed.ec != std::errc{} || parsed.ptr != end || id <= 0) {
            std::cerr << "Student ID must be a positive integer.\n";
            return 2;
        }

        const auto email_option = fields.find("--email");
        if (email_option != fields.end()) {
            const auto& email = email_option->second;
            const auto at = email.find('@');
            if (at == std::string::npos || at == 0 || at + 1 == email.size()
                || email.find('@', at + 1) != std::string::npos
                || email.find_first_of(" \t\r\n") != std::string::npos) {
                std::cerr << "Enter an email address in the form name@domain.\n";
                return 2;
            }
        }
    }
    
    try {
        pqxx::connection connection{""};
        pqxx::work transaction{connection};

        if (command == "db-check") {
            const auto result = transaction.exec1("SELECT 1");
            transaction.commit();
            std::cout << "connection_ok: " << result[0].as<int>() << '\n';
            return 0;
        }

        transaction.exec(R"sql(
            CREATE TABLE IF NOT EXISTS students (
                id BIGINT PRIMARY KEY CHECK (id > 0),
                name TEXT NOT NULL,
                surname TEXT NOT NULL,
                department TEXT NOT NULL,
                email TEXT NOT NULL
            )
        )sql");

        if (command == "add") {
            transaction.exec_params(
                "INSERT INTO students (id, name, surname, department, email) "
                "VALUES ($1, $2, $3, $4, $5)",
                id,
                fields.at("--name"),
                fields.at("--surname"),
                fields.at("--dept"),
                fields.at("--email"));
            transaction.commit();
            std::cout << "Student " << id << " added.\n";
            return 0;
        }

        if (update || remove) {
            pqxx::result result;
            if (update) {
                const auto new_value = [&fields](const char* flag) {
                    const auto entry = fields.find(flag);
                    return entry == fields.end() ? std::string{} : entry->second;
                };

                result = transaction.exec_params(R"sql(
                    UPDATE students
                    SET name = COALESCE(NULLIF($2, ''), name),
                        surname = COALESCE(NULLIF($3, ''), surname),
                        department = COALESCE(NULLIF($4, ''), department),
                        email = COALESCE(NULLIF($5, ''), email)
                    WHERE id = $1
                )sql",
                    id, new_value("--name"), new_value("--surname"),
                    new_value("--dept"), new_value("--email"));
            } else {
                result = transaction.exec_params(
                    "DELETE FROM students WHERE id = $1", id);
            }

            if (result.affected_rows() == 0) {
                std::cerr << "Student " << id << " not found.\n";
                return 1;
            }

            transaction.commit();
            std::cout << "Student " << id
                      << (update ? " updated.\n" : " deleted.\n");
            return 0;
        }

        const auto students = transaction.exec(R"sql(
            SELECT id, name, surname, department, email
            FROM students
            ORDER BY id
        )sql");
        transaction.commit();

        if (students.empty()) {
            std::cout << "No students found.\n";
            return 0;
        }

        std::cout << "ID\tName\tSurname\tDepartment\tEmail\n";
        for (const auto& student : students) {
            std::cout << student[0].c_str() << '\t'
                      << student[1].c_str() << '\t'
                      << student[2].c_str() << '\t'
                      << student[3].c_str() << '\t'
                      << student[4].c_str() << '\n';
        }
        return 0;
    } catch (const std::exception& error) {
        std::cerr << "Database operation failed: " << error.what() << '\n';
        return 1;
    }
}
