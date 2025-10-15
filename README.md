# Tap Dash

Tap Dash is a compact Flutter arcade game designed to run entirely offline. The goal is simple: tap the glowing energy orb as quickly as you can before the timer runs out. The orb darts around the arena every moment, so you need fast reflexes and sharp focus to secure a new high score.

## Gameplay

- Each round lasts **30 seconds**.
- Tap the orb to earn a point and immediately reposition it.
- Keep the streak alive to beat your personal best, which is saved locally on the device.

The game uses a subtle particle field and dynamic theming to make the action feel alive without requiring any external assets or network calls.

## Getting Started

1. [Install Flutter](https://docs.flutter.dev/get-started/install) and set up an Android emulator or connect a device.
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
3. Run the game:
   ```bash
   flutter run
   ```

## Project Structure

```
lib/
  main.dart        # Game UI, animation, and logic
analysis_options.yaml
pubspec.yaml
```

## Customising the Game

- Adjust `_gameDuration` in `lib/main.dart` to change round length.
- Change `_movementTimer` interval to speed up or slow the target.
- Modify `_BackgroundParticles` to tweak the ambient visuals.

## Why Offline?

Every piece of logic runs on the device, including high-score persistence via `shared_preferences`. This makes Tap Dash perfect for quick sessions without any network access.
