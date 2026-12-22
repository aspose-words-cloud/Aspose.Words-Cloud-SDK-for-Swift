properties([
	gitLabConnection('gitlab'),
	[$class: 'ParametersDefinitionProperty', 
		parameterDefinitions: [
			[$class: 'StringParameterDefinition', name: 'branch', defaultValue: 'master', description: 'the branch to build'],
			[$class: 'StringParameterDefinition', name: 'apiUrl', defaultValue: 'https://api-qa.aspose.cloud', description: 'api url'],
            [$class: 'BooleanParameterDefinition', name: 'ignoreCiSkip', defaultValue: false, description: 'ignore CI Skip'],
            [$class: 'StringParameterDefinition', name: 'credentialsId', defaultValue: '6839cbe8-39fa-40c0-86ce-90706f0bae5d', description: 'credentials id'],
            [$class: 'BooleanParameterDefinition', name: 'packageTesting', defaultValue: false, description: 'Testing package from repository without local sources. Used for prodhealthcheck'],
		]
	]
])

def needToBuild = false
def packageTesting = false

node('sdk-linux') {
	cleanWs()
    dir('swift') {
        try {
            stage('checkout'){
                checkout([$class: 'GitSCM', branches: [[name: params.branch]], doGenerateSubmoduleConfigurations: false, extensions: [[$class: 'LocalBranch', localBranch: "**"]], submoduleCfg: [], userRemoteConfigs: [[credentialsId: '361885ba-9425-4230-950e-0af201d90547', url: 'https://git.auckland.dynabic.com/words-cloud/words-cloud-swift.git']]])
                
                sh 'git show -s HEAD > gitMessage'
                def commitMessage = readFile('gitMessage').trim()
                echo commitMessage
                needToBuild = params.ignoreCiSkip || !commitMessage.contains('[ci skip]')
                packageTesting = params.packageTesting
                sh 'git clean -fdx'
                
                if (needToBuild) {
                    withCredentials([usernamePassword(credentialsId: params.credentialsId, passwordVariable: 'ClientSecret', usernameVariable: 'ClientId')]) {
                        sh 'mkdir -p Settings'
                        sh 'echo "{\\"ClientId\\": \\"$ClientId\\",\\"ClientSecret\\": \\"$ClientSecret\\", \\"BaseUrl\\": \\"$apiUrl\\"}" > Settings/servercreds.json'
                    }
                }
            }
            
            // HOME must point somewhere writable: a uid absent from the image's /etc/passwd resolves
            // HOME to "/", and Swift 6 fails when it cannot write its module cache there.
            if (packageTesting) {
                docker.image('swift:6.4').inside('-e HOME=/tmp') {
                    stage('build'){
                        sh "rm -rf ./Sources/AsposeWordsCloud"
                        sh "mkdir ./Sources/AsposeWordsCloudHealthProdCheck"
                        sh "cp ./Scripts/AsposeWordsCloudHealthProdCheck.swift ./Sources/AsposeWordsCloudHealthProdCheck/AsposeWordsCloudHealthProdCheck.swift"
                        sh "cp ./PackageHealthProdCheck.swift ./Package.swift"
                        sh "mv ./Tests/AsposeWordsCloudTests ./Tests/AsposeWordsCloudHealthProdCheckTests"
                        sh "swift build"
                    }
                
                    stage('tests'){
                        try{
                            sh "swift test --parallel --num-workers 1 --xunit-output tests.xml"
                        } finally{
                            junit 'tests.xml'
                        }
                        
                        if (currentBuild.result == "UNSTABLE") {
                            currentBuild.result = "FAILURE"
                        }
                    }
                    
                    stage('clean-compiled'){
                        sh "rm -rf .build"
                    }
                }
            }
            else if (needToBuild) {
                docker.image('swift:6.4').inside('-e HOME=/tmp') {
                    stage('build'){
                        sh "cp ./PackageInternalTesting.swift ./Package.swift"
                        sh "swift build"
                    }
                
                    stage('tests'){
                        try{
                            sh "chmod +x ./Scripts/runTests.sh"
                            sh "./Scripts/runTests.sh"
                        } finally{
                            junit 'tests.xml'
                        }
                        
                        if (currentBuild.result == "UNSTABLE") {
                            currentBuild.result = "FAILURE"
                        }
                    }
                    
                    stage('clean-compiled'){
                        sh "rm -rf .build"
                    }
                } 
            }
        } finally {
            deleteDir()
            cleanWs()
        }
    }
}