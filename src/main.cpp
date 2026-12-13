#include <exception>
#include <iostream>
#include <string_view>

#include <pqxx/pqxx>

int main(int argc, char* argv[]) {
    if (argc != 2 || std::string_view{argv[1]} != "db-check") {
        std::cerr << "Usage: sis db-check\n";
        return 2;
    }

    try {
        pqxx::connection connection{""};
        pqxx::work transaction{connection};
        const auto result = transaction.exec1("SELECT 1");
        transaction.commit();

        std::cout << "connection_ok: " << result[0].as<int>() << '\n';
        return 0;
    } catch (const std::exception& error) {
        std::cerr << "Database check failed: " << error.what() << '\n';
        return 1;
    }
}
