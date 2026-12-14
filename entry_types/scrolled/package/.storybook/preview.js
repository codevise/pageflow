// Percy re-runs scripts on the serialized DOM. Without this, tooltips
// from the serialized snapshot stay visible next to the fresh ones.
document.querySelectorAll('[data-floating-ui-portal]').forEach(element => element.remove());

export const parameters = { layout: 'fullscreen' };
