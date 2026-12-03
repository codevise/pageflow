import {ScrolledEntry} from 'editor/models/ScrolledEntry';

import {setupGlobals} from 'pageflow/testHelpers';
import {factories, normalizeSeed, useFakeXhr} from 'support';

describe('ScrolledEntry#extractSectionsToFragmentLibrary', () => {
  let testContext;

  beforeEach(() => {
    testContext = {};
    testContext.entry = factories.entry(ScrolledEntry, {id: 1}, {
      entryTypeSeed: normalizeSeed({
        sections: [{id: 10}, {id: 11}]
      })
    });
  });

  setupGlobals({
    entry: () => testContext.entry
  });

  useFakeXhr(() => testContext);

  it('posts to section fragment extractions of entry', () => {
    const {entry, requests} = testContext;

    entry.extractSectionsToFragmentLibrary([entry.sections.get(10)]);

    expect(requests[0].method).toBe('POST');
    expect(requests[0].url)
      .toBe('/editor/entries/1/scrolled/section_fragment_extractions');
  });

  it('posts ids of sections and title', () => {
    const {entry, requests} = testContext;

    entry.extractSectionsToFragmentLibrary([entry.sections.get(10), entry.sections.get(11)],
                                           {title: 'Intro'});

    expect(new URLSearchParams(requests[0].requestBody).getAll('section_ids[]'))
      .toEqual(['10', '11']);
    expect(new URLSearchParams(requests[0].requestBody).get('title')).toEqual('Intro');
  });

  it('posts category and library id', () => {
    const {entry, requests} = testContext;

    entry.extractSectionsToFragmentLibrary([entry.sections.get(10)], {category: 'Intros', libraryId: 5});

    const params = new URLSearchParams(requests[0].requestBody);
    expect(params.get('category')).toEqual('Intros');
    expect(params.get('library_id')).toEqual('5');
    expect(params.has('new_library_title')).toBe(false);
  });

  it('posts title of new library', () => {
    const {entry, requests} = testContext;

    entry.extractSectionsToFragmentLibrary([entry.sections.get(10)], {newLibraryTitle: 'Election'});

    const params = new URLSearchParams(requests[0].requestBody);
    expect(params.get('new_library_title')).toEqual('Election');
    expect(params.has('library_id')).toBe(false);
  });

  it('resolves once library responds without body', async () => {
    const {entry, server} = testContext;

    const extraction = entry.extractSectionsToFragmentLibrary([entry.sections.get(10)]);
    server.respond(
      'POST', '/editor/entries/1/scrolled/section_fragment_extractions',
      [201, {}, '']
    );

    await expect(extraction).resolves.toBeUndefined();
  });

  it('invalidates fragment libraries once extracted', async () => {
    const {entry, server} = testContext;
    const invalidate = jest.spyOn(entry.fragmentLibraries, 'invalidate');

    const extraction = entry.extractSectionsToFragmentLibrary([entry.sections.get(10)]);
    server.respond(
      'POST', '/editor/entries/1/scrolled/section_fragment_extractions',
      [201, {}, '']
    );
    await extraction;

    expect(invalidate).toHaveBeenCalled();
  });
});
