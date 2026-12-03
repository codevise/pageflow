import {factories} from '../factories';

describe('factories', () => {
  describe('.fragmentLibrary', () => {
    it('generates chapters for fragments', () => {
      const library = factories.fragmentLibrary({
        id: 3,
        fragments: [{title: 'Intro', category: 'Intros'}, {kind: 'contentElements'}]
      });

      expect(library.id).toEqual(3);
      expect(library.get('collections')).toEqual({
        chapters: [
          {
            id: 1, permaId: 100,
            configuration: {title: 'Intro', fragment: {category: 'Intros'}}
          },
          {
            id: 2, permaId: 200,
            configuration: {fragment: {kind: 'contentElements'}}
          }
        ],
        sections: [],
        contentElements: []
      });
    });

    it('supports passing collections', () => {
      const chapters = [{id: 5, permaId: 500, configuration: {}}];
      const sections = [{id: 6, chapterId: 5}];

      expect(factories.fragmentLibrary({chapters, sections}).get('collections'))
        .toEqual({chapters, sections, contentElements: []});
    });
  });

  describe('.fragmentLibraries', () => {
    it('creates collection of libraries with fragments', () => {
      const libraries = factories.fragmentLibraries([
        {id: 3, fragments: [{title: 'Intro', category: 'Intros'}]}
      ]);

      expect(libraries.fragments().map(fragment => fragment.get('category')))
        .toEqual(['Intros']);
    });
  });
});
