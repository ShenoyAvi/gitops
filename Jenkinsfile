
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

        stage('Checkout') {
            steps {
                checkout scm

                script {
                    env.GIT_SHA = sh(
                        script: 'git rev-parse HEAD',
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG =
                        "${env.GIT_SHA}-jenkins-${env.BUILD_NUMBER}"
                }

                echo "Source commit: ${env.GIT_SHA}"
                echo "Image tag: ${env.IMAGE_TAG}"
            }
        }

        stage('Environment Details') {
            steps {
                echo "Application: ${env.APP_NAME}"
                echo "Docker repository: ${env.DOCKER_REPO}"
                echo "Application port: ${env.APP_PORT}"

                sh '''
                    echo "Build number: $BUILD_NUMBER"
                    echo "Workspace: $WORKSPACE"
                    go version
                    docker version
                '''
            }
        }

        stage('Inspect Project') {
            steps {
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
                sh '''
                    go mod download
                    go test -v ./...
                '''
            }
        }

        stage('Build and Push Docker Image') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu

                        echo "$DOCKER_TOKEN" | docker login \
                            --username "$DOCKER_USER" \
                            --password-stdin

                        docker build \
                            -t "$DOCKER_REPO:$IMAGE_TAG" .

                        docker push "$DOCKER_REPO:$IMAGE_TAG"

                        docker logout
                    '''
                }
            }
        }

        stage('Update Helm Values') {
            steps {
                sh '''
                    set -eu

                    VALUES_FILE="go-backend/values.yaml"

                    sed -i -E \
                      "s|^([[:space:]]*repository:).*|\\1 $DOCKER_REPO|" \
                      "$VALUES_FILE"

                    sed -i -E \
                      "s|^([[:space:]]*tag:).*|\\1 $IMAGE_TAG|" \
                      "$VALUES_FILE"

                    echo "Updated Helm image configuration:"
                    grep -A 5 "^image:" "$VALUES_FILE"
                '''
            }
        }

        stage('Commit and Push Deployment Config') {
            steps {
                withCredentials([
                    gitUsernamePassword(
                        credentialsId: 'github-pat',
                        gitToolName: 'Default'
                    )
                ]) {
                    sh '''
                        set -eu

                        git config user.name "jenkins-bot"
                        git config user.email \
                            "jenkins-bot@users.noreply.github.com"

                        git add go-backend/values.yaml

                        if git diff --cached --quiet; then
                            echo "No Helm changes to commit"
                        else
                            git commit \
                              -m "chore: deploy image $IMAGE_TAG"

                            git push origin HEAD:main
                        fi
                    '''
                }
            }
        }

        stage('Deployment Triggered') {
            steps {
                echo '''
                Jenkins has pushed the updated Helm configuration.
                Argo CD will reconcile the application from Git.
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
