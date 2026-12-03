import {
  FragmentLibrariesCollection
} from 'editor/collections/FragmentLibrariesCollection';
import {ScrolledEntry} from 'editor/models/ScrolledEntry';

import {setupGlobals} from 'pageflow/testHelpers';
import {factories, useFakeXhr} from 'support';

describe('FragmentLibrariesCollection', () => {
  function library(attributes, {chapters, sections = [], contentElements = []}) {
    return {
      ...attributes,
      collections: {
        storylines: [{id: 1, permaId: 10, role: 'main'}],
        chapters,
        sections,
        contentElements,
        imageFiles: [{permaId: 7}]
      }
    };
  }

  describe('#fragments', () => {
    it('turns chapters of all libraries into fragments', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3, title: 'Shared'}, {
          chapters: [
            {id: 1, permaId: 100, configuration: {title: 'Intro'}},
            {id: 2, permaId: 200, configuration: {title: 'Outro'}}
          ]
        }),
        library({id: 4, title: 'Other'}, {
          chapters: [{id: 3, permaId: 300, configuration: {title: 'Other'}}]
        })
      ]);

      const fragments = libraries.fragments();

      expect(pluck(fragments, 'title')).toEqual(['Intro', 'Outro', 'Other']);
      expect(pluck(fragments, 'libraryId')).toEqual([3, 3, 4]);
      expect(pluck(fragments, 'chapterPermaId')).toEqual([100, 200, 300]);
    });

    it('can be filtered by library', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3}, {
          chapters: [{id: 1, permaId: 100, configuration: {title: 'Intro'}}]
        }),
        library({id: 4}, {
          chapters: [{id: 3, permaId: 300, configuration: {title: 'Other'}}]
        })
      ]);

      expect(pluck(libraries.fragments({libraryId: 4}), 'title')).toEqual(['Other']);
    });

    it('does not treat library without id as filter for all libraries', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: null}, {chapters: []}),
        library({id: 4}, {
          chapters: [{id: 3, permaId: 300, configuration: {title: 'Other'}}]
        })
      ]);

      expect(libraries.fragments({libraryId: null})).toEqual([]);
    });

    it('reads category of fragments', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3}, {
          chapters: [
            {id: 1, permaId: 100, configuration: {fragment: {category: 'Intros'}}},
            {id: 2, permaId: 200, configuration: {}}
          ]
        })
      ]);

      expect(pluck(libraries.fragments(), 'category')).toEqual(['Intros', undefined]);
    });

    it('treats chapters without fragment kind as section fragments', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3}, {
          chapters: [{id: 1, permaId: 100, configuration: {}}]
        })
      ]);

      expect(pluck(libraries.fragments(), 'kind')).toEqual(['sections']);
    });

    it('reads kind of content elements fragments', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3}, {
          chapters: [
            {id: 1, permaId: 100, configuration: {fragment: {kind: 'contentElements'}}}
          ]
        })
      ]);

      expect(pluck(libraries.fragments(), 'kind')).toEqual(['contentElements']);
    });

    it('can be filtered by kind', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3}, {
          chapters: [
            {id: 1, permaId: 100, configuration: {title: 'Intro'}},
            {
              id: 2, permaId: 200,
              configuration: {title: 'Quote', fragment: {kind: 'contentElements'}}
            }
          ]
        })
      ]);

      expect(pluck(libraries.fragments({kind: 'sections'}), 'title'))
        .toEqual(['Intro']);
      expect(pluck(libraries.fragments({kind: 'contentElements'}), 'title'))
        .toEqual(['Quote']);
    });

    it('returns the same fragment models on every call', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3}, {chapters: [{id: 1, permaId: 100, configuration: {}}]})
      ]);

      expect(libraries.fragments()[0]).toBe(libraries.fragments()[0]);
    });

    it('is empty without libraries', () => {
      const libraries = new FragmentLibrariesCollection([]);

      expect(libraries.fragments().length).toEqual(0);
    });

    it('collects sections of the fragments chapter', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3}, {
          chapters: [
            {id: 1, permaId: 100, configuration: {}},
            {id: 2, permaId: 200, configuration: {}}
          ],
          sections: [
            {id: 10, permaId: 1000, chapterId: 1},
            {id: 11, permaId: 1100, chapterId: 2},
            {id: 12, permaId: 1200, chapterId: 1}
          ]
        })
      ]);

      const fragment = libraries.fragments()[0];

      expect(fragment.get('sections').map(section => section.permaId)).toEqual([1000, 1200]);
      expect(fragment.firstSectionPermaId()).toEqual(1000);
    });
  });

  describe('#load', () => {
    let testContext;

    beforeEach(() => {
      testContext = {};
    });

    setupGlobals({
      entry: () => factories.entry(ScrolledEntry, {id: 1})
    });

    useFakeXhr(() => testContext);

    function respond(status, libraries = []) {
      testContext.server.respondWith('GET', /fragment_libraries/, [
        status, {'Content-Type': 'application/json'}, JSON.stringify(libraries)
      ]);
      testContext.server.respond();
    }

    it('resolves with libraries once fetched', async () => {
      const libraries = new FragmentLibrariesCollection();

      const promise = libraries.load();
      respond(200, [library({id: 3, title: 'Shared'}, {chapters: []})]);

      expect(await promise).toBe(libraries);
      expect(libraries.pluck('title')).toEqual(['Shared']);
    });

    it('rejects if first fetch fails', async () => {
      const libraries = new FragmentLibrariesCollection();

      const promise = libraries.load();
      respond(500);

      await expect(promise).rejects.toBeTruthy();
    });

    it('resolves without waiting for refetch once loaded', async () => {
      const libraries = new FragmentLibrariesCollection();
      const firstLoad = libraries.load();
      respond(200, [library({id: 3, title: 'Shared'}, {chapters: []})]);
      await firstLoad;

      expect(await libraries.load()).toBe(libraries);
      expect(testContext.requests).toHaveLength(2);
      expect(libraries.pluck('title')).toEqual(['Shared']);
    });

    it('updates loaded libraries in place once refetched', async () => {
      const libraries = new FragmentLibrariesCollection();
      const firstLoad = libraries.load();
      respond(200, [library({id: 3, title: 'Shared'}, {chapters: [
        {id: 1, permaId: 100, configuration: {title: 'Intro'}}
      ]})]);
      await firstLoad;
      const fragment = libraries.fragments()[0];

      await libraries.load();
      respond(200, [library({id: 3, title: 'Shared'}, {chapters: [
        {id: 1, permaId: 100, configuration: {title: 'Opener'}}
      ]})]);

      expect(libraries.fragments()[0]).toBe(fragment);
      expect(fragment.get('title')).toEqual('Opener');
    });

    it('waits for refetch once invalidated', async () => {
      const libraries = new FragmentLibrariesCollection();
      const firstLoad = libraries.load();
      respond(200, [library({id: 3, title: 'Shared'}, {chapters: []})]);
      await firstLoad;

      libraries.invalidate();
      const secondLoad = libraries.load();
      respond(200, [library({id: 3, title: 'Shared'}, {chapters: []}),
                    library({id: 4, title: 'Marketing'}, {chapters: []})]);
      await secondLoad;

      expect(libraries.pluck('title')).toEqual(['Shared', 'Marketing']);
    });

    it('keeps loaded libraries if refetch fails', async () => {
      const libraries = new FragmentLibrariesCollection();
      const firstLoad = libraries.load();
      respond(200, [library({id: 3, title: 'Shared'}, {chapters: []})]);
      await firstLoad;

      await libraries.load();
      respond(500);

      expect(libraries.pluck('title')).toEqual(['Shared']);
    });
  });

  describe('#categories', () => {
    it('returns unique categories of fragments of kind in alphabetical order', () => {
      const libraries = new FragmentLibrariesCollection([
        library({id: 3}, {
          chapters: [
            {id: 1, permaId: 100, configuration: {fragment: {category: 'Quotes',
                                                             kind: 'contentElements'}}},
            {id: 2, permaId: 200, configuration: {fragment: {category: 'Intros'}}},
            {id: 3, permaId: 300, configuration: {fragment: {kind: 'contentElements'}}}
          ]
        }),
        library({id: 4}, {
          chapters: [
            {id: 4, permaId: 400, configuration: {fragment: {category: 'Boxes',
                                                             kind: 'contentElements'}}},
            {id: 5, permaId: 500, configuration: {fragment: {category: 'Quotes',
                                                             kind: 'contentElements'}}}
          ]
        })
      ]);

      expect(libraries.categories({kind: 'contentElements'})).toEqual(['Boxes', 'Quotes']);
    });
  });

  describe('fragment collections', () => {
    const libraries = () => new FragmentLibrariesCollection([
      library({id: 3}, {
        chapters: [
          {id: 1, permaId: 100, configuration: {}},
          {id: 2, permaId: 200, configuration: {}}
        ],
        sections: [
          {id: 10, permaId: 1000, chapterId: 1},
          {id: 11, permaId: 1100, chapterId: 2}
        ],
        contentElements: [
          {id: 20, permaId: 2000, sectionId: 10},
          {id: 21, permaId: 2100, sectionId: 11}
        ]
      })
    ]);

    it('contain only the chapter, its sections and their content elements', () => {
      const {collections} = libraries().fragments()[0].attributes;

      expect(collections.chapters.map(chapter => chapter.permaId)).toEqual([100]);
      expect(collections.sections.map(section => section.permaId)).toEqual([1000]);
      expect(collections.contentElements.map(element => element.permaId)).toEqual([2000]);
    });

    it('contain files and storylines of the library', () => {
      const {collections} = libraries().fragments()[0].attributes;

      expect(collections.imageFiles).toEqual([{permaId: 7}]);
      expect(collections.storylines).toHaveLength(1);
    });

    it('contain only entries linked from content elements of the fragment', () => {
      const libraries = new FragmentLibrariesCollection([
        {
          id: 3,
          collections: {
            storylines: [],
            chapters: [
              {id: 1, permaId: 100, configuration: {}},
              {id: 2, permaId: 200, configuration: {}}
            ],
            sections: [
              {id: 10, permaId: 1000, chapterId: 1},
              {id: 11, permaId: 1100, chapterId: 2}
            ],
            contentElements: [
              {
                id: 20, permaId: 2000, sectionId: 10,
                configuration: {
                  value: [{type: 'paragraph', children: [
                    {type: 'link', href: {entry: 5, signature: 's'}, children: [{text: 'x'}]}
                  ]}]
                }
              },
              {
                id: 21, permaId: 2100, sectionId: 11,
                configuration: {itemLinks: {a: {href: {entry: 6, signature: 's'}}}}
              }
            ],
            linkedEntries: [{id: 5, title: 'Five'}, {id: 6, title: 'Six'}]
          }
        }
      ]);

      const fragments = libraries.fragments();

      expect(fragments[0].get('collections').linkedEntries.map(e => e.id)).toEqual([5]);
      expect(fragments[fragments.length - 1].get('collections').linkedEntries.map(e => e.id)).toEqual([6]);
    });

    it('contain no widgets', () => {
      const {collections} = libraries().fragments()[0].attributes;

      expect(collections.widgets).toEqual([]);
    });

    it('override collections of the entry seed', () => {
      const fragment = libraries().fragments()[0];

      const seed = fragment.seed({
        config: {theme: {}},
        collections: {
          entries: [{permaId: 5}],
          imageFiles: [{permaId: 99}],
          sections: [{permaId: 8888}]
        }
      });

      expect(seed.config).toEqual({theme: {}});
      expect(seed.collections.entries).toEqual([{permaId: 5}]);
      expect(seed.collections.imageFiles).toEqual([{permaId: 7}]);
      expect(seed.collections.sections.map(section => section.permaId)).toEqual([1000]);
    });
  });
});

function pluck(fragments, attribute) {
  return fragments.map(fragment => fragment.get(attribute));
}
