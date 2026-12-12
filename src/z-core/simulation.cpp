#include "z_core/simulation.hpp"

namespace zday {

bool Simulation::move_to(Tile destination) noexcept {
    if (!walkable(destination))
        return false;

    // Breadth-first search with horizontal neighbors first for stable ties.
    constexpr Tile directions[] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
    const auto index = [](Tile tile) { return tile.y * width + tile.x; };
    std::array<int, width * height> parent;
    parent.fill(-1);
    std::array<Tile, width * height> queue;
    queue[0] = state_.survivor;
    const int start = index(queue[0]);
    parent[start] = start;
    int tail = 1;
    for (int head = 0; head < tail; ++head) {
        const auto here = queue[head];
        if (index(here) == index(destination)) {
            // Replace the active route only after finding a complete path.
            remaining_ = 0;
            for (int i = index(here); i != start; i = parent[i])
                route_[remaining_++] = {i % width, i / width};
            return true;
        }
        for (auto d : directions) {
            Tile next{here.x + d.x, here.y + d.y};
            if (!walkable(next) || parent[index(next)] != -1)
                continue;
            parent[index(next)] = index(here);
            queue[tail++] = next;
        }
    }
    return false;
}

void Simulation::arrive() noexcept {
    if (state_.survivor == market.shelter) {
        switch (state_.carrying) {
        case Cargo::meals: state_.food += 3; break;
        case Cargo::timber: state_.walls += 2; break;
        case Cargo::recruit: ++state_.crew; break;
        case Cargo::empty: break;
        }
        state_.carrying = Cargo::empty;
    } else if (state_.carrying == Cargo::empty) {
        for (std::size_t i = 0; i < supplies.size(); ++i) {
            if (!state_.taken[i] && state_.survivor == market.sites[i]) {
                state_.taken[i] = true;
                state_.carrying = supplies[i];
                break;
            }
        }
    }
}

void Simulation::step() noexcept {
    if (remaining_ > 0) {
        state_.survivor = route_[--remaining_];
        if (remaining_ == 0) arrive();
    }
    ++state_.tick;
}

Snapshot Simulation::snapshot() const noexcept {
    return state_;
}

} // namespace zday
