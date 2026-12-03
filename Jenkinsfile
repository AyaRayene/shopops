// Pipeline CI/CD ShopOps : Build -> Trivy -> ECR -> EKS
pipeline {
    agent any

    environment {
        AWS_REGION  = 'us-east-1'
        CLUSTER     = 'eks-shopops'
        AWS_ACCOUNT = sh(script: 'aws sts get-caller-identity --query Account --output text', returnStdout: true).trim()
        REGISTRY    = "${AWS_ACCOUNT}.dkr.ecr.${AWS_REGION}.amazonaws.com"
        IMAGE       = "${REGISTRY}/retail-ui:${BUILD_NUMBER}"
        KUBECONFIG  = "${WORKSPACE}/kubeconfig"
        TMPDIR          = '/var/lib/jenkins/tmp'
        TRIVY_CACHE_DIR = '/var/lib/jenkins/.cache/trivy'
    }

    stages {
        stage('Build Docker Image') {
            steps {
                sh 'docker build -t $IMAGE src/ui'
            }
        }

        stage('Trivy Security Scan') {
            steps {
                sh 'trivy image --no-progress --severity HIGH,CRITICAL --exit-code 0 $IMAGE'
            }
        }

        stage('Push to Amazon ECR') {
            steps {
                sh '''
                    aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $REGISTRY
                    docker push $IMAGE
                '''
            }
        }

        stage('Deploy to Amazon EKS') {
            steps {
                withCredentials([string(credentialsId: 'k8s-token', variable: 'K8S_TOKEN')]) {
                    sh '''
                        aws eks update-kubeconfig --name $CLUSTER --region $AWS_REGION --kubeconfig $KUBECONFIG
                        kubectl config set-credentials deployer --token=$K8S_TOKEN
                        kubectl config set-context --current --user=deployer
                        kubectl set image deployment/ui ui=$IMAGE -n retail
                        kubectl rollout status deployment/ui -n retail --timeout=180s
                    '''
                }
            }
        }
    }

    post {
        always { cleanWs() }
    }
}
