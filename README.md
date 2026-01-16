# ML Development Template (NVIDIA GPU)

A high-performance Coder template for Machine Learning and Deep Learning workloads on Kubernetes. This template provides selectable NVIDIA GPU resources (including MIG), flexible storage options, and high CPU/RAM limits.

## Features

- **NVIDIA GPU Support**: Select between MIG (1g.5gb) for light tasks or full A100 40GB GPUs for heavy training.
- **High Performance**: Configurable up to 32 CPU cores and 128GB RAM.
- **Flexible Storage**:
    - **Personal Shared PVC**: A persistent volume shared across all your workspaces for datasets and models.
    - **Additional PVCs**: Mount existing cluster PVCs by name.
- **Deep Learning Images**: Pre-configured images for PyTorch and TensorFlow (NVIDIA NGC).

## Usage

### Parameters

| Name | Description | Default |
|------|-------------|---------|
| `cpu` | Number of CPU cores (2-32) | `4` |
| `memory` | Amount of RAM in GB (4-128) | `8` |
| `gpu` | NVIDIA GPU type (None, MIG 1g.5gb, 1x/2x A100) | `none` |
| `user_pvc` | Enable a personal shared PVC across workspaces | `false` |
| `user_pvc_size` | Size of the personal shared PVC in GB | `50` |
| `storage_class` | Storage class for PVCs | `longhorn` |
| `additional_pvcs` | Comma-separated list of existing PVCs to mount | `""` |
| `image` | Development container image | `ubuntu` |

### Mounting Data

- **Shared Data**: If `user_pvc` is enabled, your shared data is available at `/home/coder/shared`.
- **External PVCs**: Additional PVCs are mounted at `/mnt/<pvc-name>`.

## Requirements

- **Kubernetes Cluster**: With NVIDIA GPU Operator installed.
- **MIG Profiles**: The cluster must have `nvidia.com/mig-1g.5gb` resources available if using MIG.
- **StorageClass**: A StorageClass that supports `ReadWriteMany` is recommended for the `user_pvc` feature.
