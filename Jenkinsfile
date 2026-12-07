
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
    }

    stages {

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
