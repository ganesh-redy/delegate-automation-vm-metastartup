provider "google" {
    project     = "nimble-augury-465911-f3"  # Add your project ID here
    credentials = file("gcp.json")  # Add path to your service account key
}

resource "google_compute_instance" "inst" {
    name         = "instance-3"
    machine_type = "e2-medium"
    zone         = "us-east1-b"  
    
    boot_disk {
        initialize_params {
            image = "centos-stream-9"
        }
    }
    
    metadata = {
    startup-script = <<-EOT
        #!/bin/bash
        # Wait for network to be ready
        sleep 10
        
        # Install Docker and dependencies
        yum install yum-utils curl cronie -y
        dnf -y install dnf-plugins-core
        dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
        dnf install docker-ce docker-ce-cli containerd.io -y
        
        # Start and enable services
        systemctl enable --now docker
        systemctl enable --now crond
        
        # Download harness binary
        curl -L -o harness https://github.com/harness/harness-docker-runner/releases/download/v0.1.19/drone-docker-runner-linux-amd64
        chmod +x harness


        docker run -d  --cpus=1 --memory=2g --network=host --name=delegate \
            -e DELEGATE_NAME=docker-delegate-delegate25-ganesh \
            -e NEXT_GEN="true" \
            -e DELEGATE_TYPE="DOCKER" \
            -e ACCOUNT_ID=ucHySz2jQKKWQweZdXyCog \
            -e DELEGATE_TOKEN=NTRhYTY0Mjg3NThkNjBiNjMzNzhjOGQyNjEwOTQyZjY= \
            -e DELEGATE_TAGS="" \
            -e MANAGER_HOST_AND_PORT=https://app.harness.io ganesh6498/custom-delegate-main:v2gcloud
        
        # Create monitoring script
        cat > /root/shell.sh <<'EOF'
        #!/bin/bash
        
        # Configuration
        SERVER_PROCESS="harness"
        SERVER_START_CMD="sudo -E ./harness server"
        CONTAINER_NAME="delegate"
        
        # Check if harness server is running
        if pgrep -x "$SERVER_PROCESS" > /dev/null; then
            echo "Harness server is already running (PID: $(pgrep -x harness))"
        else
            echo "Harness server is not running. Starting it..."
            
            # Start the server in background
            nohup $SERVER_START_CMD > harness.log 2>&1 &
            
            echo "Waiting for harness process to start..."
            sleep 5
        fi
        
        # Check Docker container status
        CHECK_DOCKER=$(docker ps --filter "name=$CONTAINER_NAME" --filter "status=running" --format '{{.Names}}' 2>/dev/null)
        CONTAINER_STOPPED=$(docker ps -a --filter "name=$CONTAINER_NAME" --filter "status=exited" --format '{{.Names}}' 2>/dev/null)
        
        if [[ "$CHECK_DOCKER" == "$CONTAINER_NAME" ]]; then
            echo "Delegate container '$CONTAINER_NAME' is running"
        elif [[ "$CONTAINER_NAME" == "$CONTAINER_STOPPED" ]]; then
            echo "Delegate container '$CONTAINER_NAME' is stopped. Starting it..."
            docker start "$CONTAINER_NAME"
        else
            echo "Delegate container '$CONTAINER_NAME' does not exist."
            echo "Please run: docker run [options] $CONTAINER_NAME"
            docker run -d  --cpus=1 --memory=2g --network=host --name=delegate \
                -e DELEGATE_NAME=docker-delegate-delegate25-ganesh \
                -e NEXT_GEN="true" \
                -e DELEGATE_TYPE="DOCKER" \
                -e ACCOUNT_ID=ucHySz2jQKKWQweZdXyCog \
                -e DELEGATE_TOKEN=NTRhYTY0Mjg3NThkNjBiNjMzNzhjOGQyNjEwOTQyZjY= \
                -e DELEGATE_TAGS="" \
                -e MANAGER_HOST_AND_PORT=https://app.harness.io ganesh6498/custom-delegate-main:v2gcloud



            
        fi
        EOF
        
        # Make script executable
        chmod +x /root/shell.sh
        
        # Ensure crond service is running
        systemctl start crond
        systemctl enable crond
        
        # Add to crontab (proper method)
        (crontab -l 2>/dev/null; echo "* * * * * /bin/bash /root/shell.sh >> /root/cron.log 2>&1") | crontab -
        
        # Verify cron job was added
        echo "Current crontab:"
        crontab -l
        
        # Restart crond to ensure it picks up the new job
        systemctl restart crond
        
        # Run the script once immediately
        /bin/bash /root/shell.sh >> /root/initial_run.log 2>&1
        
        echo "Setup completed. Cron job is active and monitoring will run every minute."
    EOT
}
    
    network_interface {
        network = "default"
        access_config {
            # Include this to give the instance an external IP
        }
    }
    
    # Ensure we have proper dependencies
    depends_on = [
        # Add any dependencies if needed
    ]
}
