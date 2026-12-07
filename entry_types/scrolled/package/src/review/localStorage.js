export function getLocalStorage() {
  try {
    return typeof window === 'undefined' ? null : window.localStorage;
  }
  catch(e) {
    // Safari throws SecurityError when accessing window.localStorage
    // if cookies/website data are disabled.
    return null;
  }
}
