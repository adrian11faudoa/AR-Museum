const amplifyConfig = '''{
  "UserAgent": "aws-amplify-cli/2.0",
  "Version": "1.0",
  "auth": {
    "plugins": {
      "awsCognitoAuthPlugin": {
        "CognitoUserPool": {
          "Default": {
            "PoolId":      "us-east-1_CHANGEME",
            "AppClientId": "CHANGEME",
            "Region":      "us-east-1"
          }
        },
        "Auth": {
          "Default": {
            "authenticationFlowType": "USER_SRP_AUTH",
            "loginMechanisms": ["EMAIL"]
          }
        }
      }
    }
  }
}''';
