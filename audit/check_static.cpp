// Independent necessary-condition test for a fixed network orientation.
// Tanks may accept and emit without waiting. A drain never consumes water.
// Failure even with both optimizations proves that reconfiguration is required.
// A success only means that a static solution needs closer gameplay analysis.
#include <array>
#include <cstdint>
#include <iostream>
#include <sstream>
#include <string>

namespace {
constexpr int side = 5;
constexpr int cells = side * side;
constexpr int delta[] = {-side, 1, side, -1};
using Board = std::array<int, cells>;

struct Puzzle {
    int level = 0, source = 0, drain = -1;
    Board plant{}, inlet{}, count{}, current{};
    std::array<std::array<int, 4>, cells> masks{};
    std::uint64_t tested = 0, connected = 0;

    bool load(std::istream& in) {
        in >> level >> source >> drain;
        if (!in || source < 0 || source >= cells) return false;
        for (auto& x : plant) in >> x;
        for (auto& x : inlet) in >> x;
        for (int i = 0; i < cells; ++i) {
            in >> count[i];
            if (count[i] < 1 || count[i] > 4) return false;
            for (int j = 0; j < count[i]; ++j) in >> masks[i][j];
        }
        return static_cast<bool>(in);
    }

    bool reach_all() const {
        Board queue{}, seen{};
        queue[0] = source;
        seen[source] = 1;
        int end = 1;
        for (int t = 0; t < end; ++t) {
            const int i = queue[t];
            if (plant[i] || i == drain) continue;
            for (int k = 0; k < 4; ++k) {
                if ((k == 1 && i % side == side-1) || (k == 3 && i % side == 0)) continue;
                const int j = i + delta[k];
                if (j < 0 || j >= cells || seen[j]) continue;
                if (inlet[i] == j || (inlet[j] != -1 && inlet[j] != i)) continue;
                if (!(current[i] & (1 << k)) || !(current[j] & (1 << ((k+2)%4)))) continue;
                seen[j] = 1;
                queue[end++] = j;
            }
        }
        for (int i = 0; i < cells; ++i) if (plant[i] && !seen[i]) return false;
        return true;
    }

    void enumerate(int i) {
        if (i == cells) {
            ++tested;
            if (reach_all()) ++connected;
            return;
        }
        for (int j = 0; j < count[i]; ++j) {
            current[i] = masks[i][j];
            enumerate(i+1);
        }
    }
};
} // namespace

int main() {
    int levels = 0;
    std::uint64_t configurations = 0, connected = 0;
    std::string line;
    while (std::getline(std::cin, line)) {
        if (line.compare(0, 7, "STATIC ") != 0) continue;
        std::istringstream fields(line.substr(7));
        Puzzle puzzle;
        if (!puzzle.load(fields)) return 2;
        puzzle.enumerate(0);
        ++levels;
        configurations += puzzle.tested;
        connected += puzzle.connected;
        std::cout << "level " << puzzle.level << " tested " << puzzle.tested
                  << " connected " << puzzle.connected << '\n';
    }
    std::cout << "levels " << levels << " tested " << configurations
              << " connected " << connected << '\n';
    return (levels == 32 && connected == 0) ? 0 : 1;
}
