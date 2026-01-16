terraform {
  required_providers {
    coder = {
      source = "coder/coder"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
    }
    external = {
      source = "hashicorp/external"
    }
  }
}

provider "coder" {
}

variable "use_kubeconfig" {
  type        = bool
  description = <<-EOF
  Use host kubeconfig? (true/false)

  Set this to false if the Coder host is itself running as a Pod on the same
  Kubernetes cluster as you are deploying workspaces to.

  Set this to true if the Coder host is running outside the Kubernetes cluster
  for workspaces.  A valid "~/.kube/config" must be present on the Coder host.
  EOF
  default     = false
}

variable "namespace" {
  type        = string
  description = "The Kubernetes namespace to create workspaces in (must exist prior to creating workspaces). If the Coder host is itself running as a Pod on the same Kubernetes cluster as you are deploying workspaces to, set this to the same namespace."
  default     = "coder"
}

data "coder_parameter" "cpu" {
  name         = "cpu"
  display_name = "CPU"
  description  = "The number of CPU cores"
  default      = "4"
  icon         = "/icon/memory.svg"
  mutable      = true
  order        = 1
  option {
    name  = "2 Cores"
    value = "2"
  }
  option {
    name  = "4 Cores"
    value = "4"
  }
  option {
    name  = "8 Cores"
    value = "8"
  }
  option {
    name  = "16 Cores"
    value = "16"
  }
  option {
    name  = "32 Cores"
    value = "32"
  }
}

data "coder_parameter" "memory" {
  name         = "memory"
  display_name = "Memory"
  description  = "The amount of memory in GB"
  default      = "8"
  icon         = "/icon/memory.svg"
  mutable      = true
  order        = 2
  option {
    name  = "4 GB"
    value = "4"
  }
  option {
    name  = "8 GB"
    value = "8"
  }
  option {
    name  = "16 GB"
    value = "16"
  }
  option {
    name  = "32 GB"
    value = "32"
  }
  option {
    name  = "64 GB"
    value = "64"
  }
  option {
    name  = "128 GB"
    value = "128"
  }
}

data "coder_parameter" "gpu" {
  name         = "gpu"
  display_name = "GPU"
  description  = "Select NVIDIA GPU type"
  default      = "none"
  icon         = "/icon/nvidia.svg"
  mutable      = true
  order        = 3
  option {
    name  = "None"
    value = "none"
  }
  option {
    name  = "MIG 1g.5gb"
    value = "nvidia.com/mig-1g.5gb"
  }
  option {
    name  = "1x A100 40GB"
    value = "nvidia.com/gpu:1"
  }
  option {
    name  = "2x A100 40GB"
    value = "nvidia.com/gpu:2"
  }
}

data "coder_parameter" "user_pvc" {
  name         = "user_pvc"
  display_name = "Personal Shared PVC"
  description  = "Enable a persistent PVC shared across all your workspaces"
  default      = "false"
  type         = "bool"
  icon         = "/icon/folder.svg"
  mutable      = true
  order        = 6
}

data "coder_parameter" "user_pvc_size" {
  name         = "user_pvc_size"
  display_name = "Personal Shared PVC Size"
  description  = "The size of the shared PVC in GB"
  default      = "50"
  type         = "number"
  icon         = "/emojis/1f4be.png"
  mutable      = true
  order        = 7
  validation {
    min = 1
    max = 9999
  }
}

data "coder_parameter" "additional_pvcs" {
  name         = "additional_pvcs"
  display_name = "Additional PVCs"
  description  = "Comma-separated list of existing PVCs to mount (e.g. 'data-pvc,models-pvc')"
  default      = ""
  icon         = "/icon/database.svg"
  mutable      = true
  order        = 8
}

data "coder_parameter" "image" {
  name         = "image"
  display_name = "Image"
  description  = "Select the development image"
  default      = "codercom/enterprise-base:ubuntu"
  icon         = "/icon/docker.svg"
  mutable      = true
  order        = 4
  option {
    name  = "Ubuntu Base"
    value = "codercom/enterprise-base:ubuntu"
  }
  option {
    name  = "PyTorch (NVIDIA NGC)"
    value = "nvcr.io/nvidia/pytorch:23.10-py3"
  }
  option {
    name  = "TensorFlow (NVIDIA NGC)"
    value = "nvcr.io/nvidia/tensorflow:23.10-tf2-py3"
  }
}

data "coder_parameter" "home_disk_size" {
  name         = "home_disk_size"
  display_name = "Home disk size"
  description  = "The size of the home disk in GB"
  default      = "10"
  type         = "number"
  icon         = "/emojis/1f4be.png"
  mutable      = false
  order        = 5
  validation {
    min = 1
    max = 99999
  }
}

data "coder_parameter" "storage_class" {
  name         = "storage_class"
  display_name = "Storage Class"
  description  = "The storage class to use for PVCs"
  default      = "longhorn"
  icon         = "/icon/database.svg"
  mutable      = false
  order        = 9
}

provider "kubernetes" {
  # Authenticate via ~/.kube/config or a Coder-specific ServiceAccount, depending on admin preferences
  config_path = var.use_kubeconfig == true ? "~/.kube/config" : null
}

data "coder_workspace" "me" {}
data "coder_workspace_owner" "me" {}

resource "coder_agent" "main" {
  os             = "linux"
  arch           = "amd64"
  startup_script = <<-EOT
    set -e

    # Install the latest code-server.
    # Append "--version x.x.x" to install a specific version of code-server.
    curl -fsSL https://code-server.dev/install.sh | sh -s -- --method=standalone --prefix=/tmp/code-server

    # Start code-server in the background.
    /tmp/code-server/bin/code-server --auth none --port 13337 >/tmp/code-server.log 2>&1 &
  EOT

  # The following metadata blocks are optional. They are used to display
  # information about your workspace in the dashboard. You can remove them
  # if you don't want to display any information.
  # For basic resources, you can use the `coder stat` command.
  # If you need more control, you can write your own script.
  metadata {
    display_name = "CPU Usage"
    key          = "0_cpu_usage"
    script       = "coder stat cpu"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "RAM Usage"
    key          = "1_ram_usage"
    script       = "coder stat mem"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "Home Disk"
    key          = "3_home_disk"
    script       = "coder stat disk --path $${HOME}"
    interval     = 60
    timeout      = 1
  }

  metadata {
    display_name = "CPU Usage (Host)"
    key          = "4_cpu_usage_host"
    script       = "coder stat cpu --host"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "Memory Usage (Host)"
    key          = "5_mem_usage_host"
    script       = "coder stat mem --host"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "Load Average (Host)"
    key          = "6_load_host"
    # get load avg scaled by number of cores
    script   = <<EOT
      echo "`cat /proc/loadavg | awk '{ print $1 }'` `nproc`" | awk '{ printf "%0.2f", $1/$2 }'
    EOT
    interval = 60
    timeout  = 1
  }
}

# code-server
resource "coder_app" "code-server" {
  agent_id     = coder_agent.main.id
  slug         = "code-server"
  display_name = "code-server"
  icon         = "/icon/code.svg"
  url          = "http://localhost:13337?folder=/home/coder"
  subdomain    = false
  share        = "owner"

  healthcheck {
    url       = "http://localhost:13337/healthz"
    interval  = 3
    threshold = 10
  }
}

data "external" "pvc_exists" {
  program = ["sh", "-c", "if kubectl get pvc coder-user-${data.coder_workspace_owner.me.name}-shared -n ${var.namespace} >/dev/null 2>&1; then echo '{\"exists\": \"true\"}'; else echo '{\"exists\": \"false\"}'; fi"]
}

resource "kubernetes_persistent_volume_claim" "home" {
  metadata {
    name      = "coder-${data.coder_workspace.me.id}-home"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/name"     = "coder-pvc"
      "app.kubernetes.io/instance" = "coder-pvc-${data.coder_workspace.me.id}"
      "app.kubernetes.io/part-of"  = "coder"
      //Coder-specific labels.
      "com.coder.resource"       = "true"
      "com.coder.workspace.id"   = data.coder_workspace.me.id
      "com.coder.workspace.name" = data.coder_workspace.me.name
      "com.coder.user.id"        = data.coder_workspace_owner.me.id
      "com.coder.user.username"  = data.coder_workspace_owner.me.name
    }
    annotations = {
      "com.coder.user.email" = data.coder_workspace_owner.me.email
    }
  }
  wait_until_bound = false
  spec {
    access_modes = ["ReadWriteOnce"]
    storage_class_name = data.coder_parameter.storage_class.value
    resources {
      requests = {
        storage = "${data.coder_parameter.home_disk_size.value}Gi"
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim" "user_shared" {
  count = (data.coder_parameter.user_pvc.value == "true" && data.external.pvc_exists.result.exists == "false") ? 1 : 0
  metadata {
    name      = "coder-user-${data.coder_workspace_owner.me.name}-shared"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/name"    = "coder-user-pvc"
      "app.kubernetes.io/part-of" = "coder"
      "com.coder.resource"        = "true"
      "com.coder.user.id"         = data.coder_workspace_owner.me.id
      "com.coder.user.username"   = data.coder_workspace_owner.me.name
    }
  }
  wait_until_bound = false
  spec {
    access_modes = ["ReadWriteMany"] # Use ReadWriteMany for sharing across workspaces
    storage_class_name = data.coder_parameter.storage_class.value
    resources {
      requests = {
        storage = "${data.coder_parameter.user_pvc_size.value}Gi"
      }
    }
  }

  lifecycle {
    ignore_changes = [
      spec.0.resources.0.requests["storage"]
    ]
  }
}

resource "kubernetes_deployment" "main" {
  count = data.coder_workspace.me.start_count
  depends_on = [
    kubernetes_persistent_volume_claim.home
  ]
  wait_for_rollout = false
  metadata {
    name      = "coder-${data.coder_workspace.me.id}"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/name"     = "coder-workspace"
      "app.kubernetes.io/instance" = "coder-workspace-${data.coder_workspace.me.id}"
      "app.kubernetes.io/part-of"  = "coder"
      "com.coder.resource"         = "true"
      "com.coder.workspace.id"     = data.coder_workspace.me.id
      "com.coder.workspace.name"   = data.coder_workspace.me.name
      "com.coder.user.id"          = data.coder_workspace_owner.me.id
      "com.coder.user.username"    = data.coder_workspace_owner.me.name
    }
    annotations = {
      "com.coder.user.email" = data.coder_workspace_owner.me.email
    }
  }

  spec {
    replicas = 1
    selector {
      match_labels = {
        "app.kubernetes.io/name"     = "coder-workspace"
        "app.kubernetes.io/instance" = "coder-workspace-${data.coder_workspace.me.id}"
        "app.kubernetes.io/part-of"  = "coder"
        "com.coder.resource"         = "true"
        "com.coder.workspace.id"     = data.coder_workspace.me.id
        "com.coder.workspace.name"   = data.coder_workspace.me.name
        "com.coder.user.id"          = data.coder_workspace_owner.me.id
        "com.coder.user.username"    = data.coder_workspace_owner.me.name
      }
    }
    strategy {
      type = "Recreate"
    }

    template {
      metadata {
        labels = {
          "app.kubernetes.io/name"     = "coder-workspace"
          "app.kubernetes.io/instance" = "coder-workspace-${data.coder_workspace.me.id}"
          "app.kubernetes.io/part-of"  = "coder"
          "com.coder.resource"         = "true"
          "com.coder.workspace.id"     = data.coder_workspace.me.id
          "com.coder.workspace.name"   = data.coder_workspace.me.name
          "com.coder.user.id"          = data.coder_workspace_owner.me.id
          "com.coder.user.username"    = data.coder_workspace_owner.me.name
        }
      }
      spec {
        security_context {
          run_as_user     = 1000
          fs_group        = 1000
          run_as_non_root = true
        }

        container {
          name              = "dev"
          image             = data.coder_parameter.image.value
          image_pull_policy = "Always"
          command           = ["sh", "-c", coder_agent.main.init_script]
          security_context {
            run_as_user = "1000"
          }
          env {
            name  = "CODER_AGENT_TOKEN"
            value = coder_agent.main.token
          }
          env {
            name  = "USER"
            value = "coder"
          }
          env {
            name  = "HOME"
            value = "/home/coder"
          }
          working_dir = "/home/coder"
          resources {
            requests = {
              "cpu"    = "250m"
              "memory" = "512Mi"
            }
            limits = merge(
              {
                "cpu"    = "${data.coder_parameter.cpu.value}"
                "memory" = "${data.coder_parameter.memory.value}Gi"
              },
              data.coder_parameter.gpu.value == "none" ? {} : (
                length(split(":", data.coder_parameter.gpu.value)) > 1 ? {
                  (split(":", data.coder_parameter.gpu.value)[0]) = split(":", data.coder_parameter.gpu.value)[1]
                } : {
                  (data.coder_parameter.gpu.value) = "1"
                }
              )
            )
          }
          volume_mount {
            mount_path = "/home/coder"
            name       = "home"
            read_only  = false
          }

          dynamic "volume_mount" {
            for_each = data.coder_parameter.user_pvc.value == "true" ? [1] : []
            content {
              mount_path = "/home/coder/shared"
              name       = "user-shared"
              read_only  = false
            }
          }

          dynamic "volume_mount" {
            for_each = compact(split(",", data.coder_parameter.additional_pvcs.value))
            content {
              mount_path = "/mnt/${volume_mount.value}"
              name       = "pvc-${volume_mount.value}"
              read_only  = false
            }
          }
        }

        volume {
          name = "home"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim.home.metadata.0.name
            read_only  = false
          }
        }

        dynamic "volume" {
          for_each = data.coder_parameter.user_pvc.value == "true" ? [1] : []
          content {
            name = "user-shared"
            persistent_volume_claim {
              claim_name = "coder-user-${data.coder_workspace_owner.me.name}-shared"
              read_only  = false
            }
          }
        }

        dynamic "volume" {
          for_each = compact(split(",", data.coder_parameter.additional_pvcs.value))
          content {
            name = "pvc-${volume.value}"
            persistent_volume_claim {
              claim_name = volume.value
              read_only  = false
            }
          }
        }

        affinity {
          // This affinity attempts to spread out all workspace pods evenly across
          // nodes.
          pod_anti_affinity {
            preferred_during_scheduling_ignored_during_execution {
              weight = 1
              pod_affinity_term {
                topology_key = "kubernetes.io/hostname"
                label_selector {
                  match_expressions {
                    key      = "app.kubernetes.io/name"
                    operator = "In"
                    values   = ["coder-workspace"]
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}