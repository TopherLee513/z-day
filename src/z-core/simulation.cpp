#include "z_core/simulation.hpp"

namespace zday {

bool Simulation::move_to(Tile destination) noexcept {
    if (destination.x < 0 || destination.x >= width ||
        destination.y < 0 || destination.y >= height) {
        return false;
    }

    destination_ = destination;
    return true;
}

void Simulation::step() noexcept {
    auto &survivor = state_.survivor;

    // An empty map only needs a stable, horizontal-first movement rule.
    if (survivor.x != destination_.x) {
        survivor.x += survivor.x < destination_.x ? 1 : -1;
    } else if (survivor.y != destination_.y) {
        survivor.y += survivor.y < destination_.y ? 1 : -1;
    }

    ++state_.tick;
}

Snapshot Simulation::snapshot() const noexcept {
    return state_;
}

} // namespace zday
