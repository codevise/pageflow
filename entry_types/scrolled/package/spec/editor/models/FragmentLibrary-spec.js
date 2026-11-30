import {FragmentLibrary} from 'editor/models/FragmentLibrary';

describe('FragmentLibrary', () => {
  function libraryAttributes(chapters) {
    return {
      id: 3,
      collections: {
        chapters,
        sections: [],
        contentElements: []
      }
    };
  }

  it('turns chapters into fragments', () => {
    const library = new FragmentLibrary(libraryAttributes([
      {id: 1, permaId: 100, configuration: {title: 'Intro'}},
      {id: 2, permaId: 200, configuration: {title: 'Outro'}}
    ]));

    expect(library.fragments.pluck('title')).toEqual(['Intro', 'Outro']);
    expect(library.fragments.pluck('key')).toEqual(['3-100', '3-200']);
  });

  it('keeps fragment models when collections change', () => {
    const library = new FragmentLibrary(libraryAttributes([
      {id: 1, permaId: 100, configuration: {title: 'Intro'}}
    ]));
    const fragment = library.fragments.first();

    library.set(libraryAttributes([
      {id: 1, permaId: 100, configuration: {title: 'Opener'}},
      {id: 2, permaId: 200, configuration: {title: 'Outro'}}
    ]));

    expect(library.fragments.first()).toBe(fragment);
    expect(fragment.get('title')).toEqual('Opener');
    expect(library.fragments.pluck('title')).toEqual(['Opener', 'Outro']);
  });
});
