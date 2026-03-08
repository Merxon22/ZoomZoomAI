import torch
import torch.nn as nn
from stable_baselines3.common.torch_layers import BaseFeaturesExtractor
from gymnasium import spaces
import numpy as np

class LidarCnnExtractor(BaseFeaturesExtractor):
    def __init__(self, observation_space: spaces.Dict, features_dim: int = 256):
        super().__init__(observation_space, features_dim)

        self.n_lidar_rays = 29
        self.n_direction_dims = 3
        
        # Extract the actual Box space from the Dict observation space
        obs_box_space = observation_space.spaces['obs']
        total_obs_size = obs_box_space.shape[0]

        # Verify dimensions match
        expected_size = self.n_lidar_rays + self.n_direction_dims
        assert total_obs_size == expected_size, \
            f'Expected {expected_size} observations, but got {total_obs_size}'

        # 1D CNN for lidar data - single channel input (no frame stacking)
        self.lidar_cnn = nn.Sequential(
            nn.Conv1d(1, 32, kernel_size=3, padding=1),
            nn.ReLU(),
            nn.Conv1d(32, 64, kernel_size=3, padding=1),
            nn.ReLU(),
            nn.Flatten()
        )
        cnn_output_size = 64 * self.n_lidar_rays

        # Linear layer for direction input
        self.direction_linear = nn.Sequential(
            nn.Linear(self.n_direction_dims, 32),
            nn.ReLU(),
        )

        combined_size = cnn_output_size + 32
        self.combine = nn.Sequential(
            nn.Linear(combined_size, features_dim),
            nn.ReLU(),
        )

    def forward(self, observations: torch.Tensor) -> torch.Tensor:
        batch_size = observations['obs'].shape[0]
        
        # Extract the 'obs' tensor from the dict
        obs_tensor = observations['obs']

        # Split lidar and direction data
        lidar_data = obs_tensor[:, :self.n_lidar_rays]  # (batch, n_lidar_rays)
        direction_data = obs_tensor[:, self.n_lidar_rays:]  # (batch, 3)

        # Add channel dimension for CNN: (batch, 1, n_lidar_rays)
        lidar_data = lidar_data.unsqueeze(1)
        
        # Process lidar data through CNN
        lidar_features = self.lidar_cnn(lidar_data)

        # Process direction data through linear layer
        direction_features = self.direction_linear(direction_data)

        # Combine both feature streams
        combined = torch.cat((lidar_features, direction_features), dim=1)
        return self.combine(combined)
       