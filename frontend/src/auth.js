import {
  AuthenticationDetails,
  CognitoUser,
  CognitoUserAttribute,
  CognitoUserPool,
} from "amazon-cognito-identity-js";

let pool;

export function initAuth(config) {
  pool = new CognitoUserPool({ UserPoolId: config.userPoolId, ClientId: config.clientId });
}

const userFor = (email) => new CognitoUser({ Username: email, Pool: pool });

export function signUp(email, password) {
  const attrs = [new CognitoUserAttribute({ Name: "email", Value: email })];
  return new Promise((resolve, reject) =>
    pool.signUp(email, password, attrs, null, (err, result) => (err ? reject(err) : resolve(result)))
  );
}

export function confirmSignUp(email, code) {
  return new Promise((resolve, reject) =>
    userFor(email).confirmRegistration(code, true, (err, result) => (err ? reject(err) : resolve(result)))
  );
}

export function signIn(email, password) {
  const details = new AuthenticationDetails({ Username: email, Password: password });
  return new Promise((resolve, reject) =>
    userFor(email).authenticateUser(details, {
      onSuccess: (session) => resolve(session.getIdToken().getJwtToken()),
      onFailure: reject,
    })
  );
}

/** Returns a valid ID token (refreshing if needed) or null when signed out. */
export function currentToken() {
  const user = pool?.getCurrentUser();
  if (!user) return Promise.resolve(null);
  return new Promise((resolve) =>
    user.getSession((err, session) => resolve(err || !session?.isValid() ? null : session.getIdToken().getJwtToken()))
  );
}

export function signOut() {
  pool?.getCurrentUser()?.signOut();
}
