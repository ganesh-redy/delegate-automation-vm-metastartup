provider "google" {
  credentials = file("gcp.json") # Path to your GCP service account JSON key
  project     = "ganesh-project-469710"           # Replace with your GCP project ID
  region      = "us-central1"                 # Set your GCP region
}

# Local Variables
locals {
  ssh_public_key = file("/root/.ssh/id_rsa.pub") # Load the public SSH key from file
}

# Google Compute Instance Resource
resource "google_compute_instance" "centos_instance" {
  name         = "centos-vm2"
  machine_type = "e2-medium"
  zone         = "us-central1-a"

  # OS Image: CentOS
  boot_disk {
    initialize_params {
      image = "centos-stream-9"
    }
  }

  # Network Configuration
  network_interface {
    network = "default"
    access_config {}
  }

  # Inject SSH public key for the default 'centos' user
  metadata = {
    ssh-keys = "centos:${local.ssh_public_key}"
  }

  # Remote Exec Provisioner: Create a new user and set up SSH
  provisioner "remote-exec" {
    inline = [
        "mkdir -p /home/centos/one"

    ]
    connection {
      type        = "ssh"
      user        = "centos"                          # Use the default user for the initial connection
      private_key = file("/root/.ssh/id_rsa")         # Path to your private SSH key
      host        = self.network_interface[0].access_config[0].nat_ip
    }
  }

  # File Provisioner: Upload a file to the new user's home directory
  provisioner "file" {
    source      = "/root/provisioner/f1"           # Replace with your local file path
    destination = "/home/centos/one/"                 # Path on the VM
    connection {
      type        = "ssh"
      user        = "centos"                      # Connect as the new user
      private_key = file("/root/.ssh/id_rsa")        # Path to your private SSH key
      host        = self.network_interface[0].access_config[0].nat_ip
    }
  }
  provisioner "local-exec" {
    command = "lsblk -T"
    
  }
}
