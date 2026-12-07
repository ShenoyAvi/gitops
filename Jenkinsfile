
pipeline {
    agent any

    environment {
        APP_NAME = 'go-backend'
        DOCKER_REPO = 'avinashshenoy5/go-backend'
        APP_PORT = '8070'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
    }

    stages {

        stage('Environment Details') {
            steps {
                echo "Application: ${env.APP_NAME}"
                echo "Docker repository: ${env.DOCKER_REPO}"
                echo "Application port: ${env.APP_PORT}"

                sh '''
                    echo "Build number: $BUILD_NUMBER"
                    echo "Job name: $JOB_NAME"
                    echo "Workspace: $WORKSPACE"
                '''
            }
        }

        stage('Checkout') {
            steps {
                echo 'Checking out GitHub repository'

                checkout scm

                sh '''
                    echo "Repository checkout successful"
                    echo "Current directory:"
                    pwd

                    echo "Git commit:"
                    git rev-parse --short HEAD

                    echo "Repository files:"
                    ls -la
                '''
            }
        }

        stage('Inspect Project') {
            steps {
                echo 'Inspecting Go application'

                sh '''
                    echo "Go module:"
                    cat go.mod

                    echo "Application source:"
                    ls -la cmd/
                '''
            }
        }

        stage('Go Tests') {
            steps {
                echo 'Running Go application tests'
                sh '''
                    echo "Go version:"
                    go version

                    echo "Downloading Go dependencies:"
                    go mod download

                    echo "Running test suite:"
                    go test -v ./...
                '''
            }
        }
    }

    post {
        success {
            echo 'Jenkins pipeline completed successfully!'
        }

        failure {
            echo 'Jenkins pipeline failed!'
        }

        always {
            echo 'Pipeline execution finished.'
        }
    }
}
