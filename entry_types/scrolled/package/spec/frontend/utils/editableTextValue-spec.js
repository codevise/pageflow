import {editableTextValueToPlainText} from 'frontend/utils/editableTextValue';

describe('editableTextValueToPlainText', () => {
  it('returns empty string for undefined', () => {
    const result = editableTextValueToPlainText(undefined);

    expect(result).toBe('');
  });

  it('concatenates text of inline nodes', () => {
    const result = editableTextValueToPlainText([
      {
        type: 'paragraph',
        children: [
          {text: 'See '},
          {type: 'link', href: 'https://example.com', children: [{text: 'here'}]},
          {text: '.'}
        ]
      }
    ]);

    expect(result).toBe('See here.');
  });

  it('separates blocks with spaces', () => {
    const result = editableTextValueToPlainText([
      {type: 'paragraph', children: [{text: 'First'}]},
      {type: 'paragraph', children: [{text: 'Second'}]}
    ]);

    expect(result).toBe('First Second');
  });

  it('collapses whitespace', () => {
    const result = editableTextValueToPlainText([
      {type: 'paragraph', children: [{text: '  Some \n text  '}]},
      {type: 'paragraph', children: [{text: ''}]}
    ]);

    expect(result).toBe('Some text');
  });
});
