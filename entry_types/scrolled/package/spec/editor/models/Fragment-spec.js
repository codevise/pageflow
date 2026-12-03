import {Fragment} from 'editor/models/Fragment';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';
import {ScrolledEntry} from 'editor/models/ScrolledEntry';

import {setupGlobals} from 'pageflow/testHelpers';
import {factories, normalizeSeed, useEditorGlobals, useFakeXhr} from 'support';

describe('Fragment', () => {
  describe('#seed with section', () => {
    const {createEntry} = useEditorGlobals();

    function createFragment() {
      return new Fragment({
        sections: [{id: 10, permaId: 1000}],
        collections: {
          sections: [{id: 10, permaId: 1000, chapterId: 1, configuration: {}}],
          contentElements: [
            {id: 20, permaId: 2000, sectionId: 10, typeName: 'heading', configuration: {}}
          ]
        }
      });
    }

    function entrySeed() {
      return normalizeSeed();
    }

    function fragmentSection(seed) {
      return seed.collections.sections.find(section => section.permaId === 1000);
    }

    it('uses layout, appearance and invert of section', () => {
      const entry = createEntry({
        sections: [{id: 1, configuration: {
          layout: 'center', appearance: 'cards', invert: true, transition: 'fade'
        }}]
      });

      const seed = createFragment().seed(entrySeed(), {section: entry.sections.get(1)});

      expect(fragmentSection(seed).configuration).toEqual({
        layout: 'center', appearance: 'cards', invert: true
      });
    });

    it('ignores backdrop of section', () => {
      const entry = createEntry({
        sections: [{id: 1, configuration: {backdrop: {color: '#f00'}}}]
      });

      const seed = createFragment().seed(entrySeed(), {section: entry.sections.get(1)});

      expect(fragmentSection(seed).configuration).not.toHaveProperty('backdrop');
    });

    it('does not change fragment without section', () => {
      const fragment = createFragment();

      const seed = fragment.seed(entrySeed());

      expect(seed.collections.sections).toEqual(fragment.get('collections').sections);
    });
  });

  describe('#save', () => {
    let testContext;

    beforeEach(() => {
      testContext = {};
    });

    setupGlobals({
      entry: () => factories.entry(ScrolledEntry, {id: 1})
    });

    useFakeXhr(() => testContext);

    function createLibraries() {
      return new FragmentLibrariesCollection([{
        id: 3,
        collections: {
          chapters: [
            {id: 1, permaId: 100, configuration: {title: 'Intro', fragment: {category: 'Intros'}}},
            {id: 2, permaId: 200, configuration: {title: 'Outro'}}
          ],
          sections: [],
          contentElements: []
        }
      }]);
    }

    function respond(status) {
      testContext.server.respondWith('PATCH', /fragments/, [status, {}, '']);
      testContext.server.respond();
    }

    it('patches title and category of fragment in library', () => {
      const libraries = createLibraries();

      libraries.fragments()[0].save({title: 'Opener', category: 'Openers'}, {patch: true});

      const request = testContext.requests[0];
      expect(request.method).toBe('PATCH');
      expect(request.url).toBe('/editor/entries/1/scrolled/fragment_libraries/3/fragments/100');
      expect(JSON.parse(request.requestBody)).toEqual({title: 'Opener', category: 'Openers'});
    });

    it('updates fragments and categories of library', () => {
      const libraries = createLibraries();

      libraries.fragments()[0].save({title: 'Opener', category: 'Openers'},
                                         {patch: true, wait: true});
      respond(204);

      expect(libraries.fragments().map(fragment => fragment.get('title')))
        .toEqual(['Opener', 'Outro']);
      expect(libraries.categories()).toEqual(['Openers']);
    });
  });
});
