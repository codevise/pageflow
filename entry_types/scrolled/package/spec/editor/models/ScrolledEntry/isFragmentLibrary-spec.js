import {useEditorGlobals} from 'support';

describe('ScrolledEntry#isFragmentLibrary', () => {
  const {createEntry} = useEditorGlobals();

  it('returns true if entry has fragment library attribute', () => {
    const entry = createEntry({entryAttributes: {fragment_library: 'shared'}});

    expect(entry.isFragmentLibrary()).toEqual(true);
  });

  it('returns false by default', () => {
    const entry = createEntry({});

    expect(entry.isFragmentLibrary()).toEqual(false);
  });
});
