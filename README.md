# RacingCarAI

RacingCarAI is a Godot 4 racing project that combines player driving and reinforcement learning driven AI cars.

The AI agents use LIDAR-style ray sensors to observe the track, then feed those readings into a PPO policy through `godot_rl_agents` and Stable-Baselines3.

## Project Overview

- Engine: Godot 4.6
- Language: GDScript and C#
- RL library: Stable-Baselines3
- Godot integration: `godot_rl_agents`
- Main observation input: LIDAR distances plus direction to the next checkpoint

## How It Works

- Each AI vehicle casts LIDAR rays around the car to measure nearby obstacles.
- The vehicle controller builds an observation vector from those sensor readings and the direction to the next checkpoint.
- A PPO agent uses that observation to output steering and throttle actions.
- Rewards are based on checkpoint progress, movement toward the next checkpoint, and penalties such as terrain collisions or wrong checkpoint order.