export function editableTextValueToPlainText(value) {
  return (value || []).map(nodeText).join(' ').replace(/\s+/g, ' ').trim();
}

function nodeText(node) {
  if (typeof node.text === 'string') {
    return node.text;
  }

  return (node.children || []).map(nodeText).join('');
}
