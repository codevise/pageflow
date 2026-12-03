import {factories as base} from 'pageflow/testHelpers';
import {normalizeSeed} from 'pageflow-scrolled/testHelpers';
import {extend} from 'editor/api';

import {ScrolledEntry} from 'editor/models/ScrolledEntry';
import {ContentElement} from 'editor/models/ContentElement';
import {FragmentLibrary} from 'editor/models/FragmentLibrary';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';

export const factories = {
  ...base,

  contentElement(attributes) {
    return new ContentElement(attributes);
  },

  scrolledEntry(attributes, {seed, ...otherEntryOptions} = {}) {
    return base.entry(
      ScrolledEntry,
      attributes,
      {
        entryTypeSeed: normalizeSeed(seed || {}),
        ...otherEntryOptions
      }
    );
  },

  fragmentLibrary({
    fragments = [],
    chapters = fragments.map(fragmentChapter),
    sections = [],
    contentElements = [],
    ...attributes
  } = {}) {
    return new FragmentLibrary({
      ...attributes,
      collections: {chapters, sections, contentElements}
    });
  },

  fragmentLibraries(libraries = []) {
    return new FragmentLibrariesCollection(
      libraries.map(attributes => factories.fragmentLibrary(attributes))
    );
  },

  editorApi() {
    return extend(base.editorApi());
  }
}

function fragmentChapter({title, kind, category}, index) {
  return {
    id: index + 1,
    permaId: (index + 1) * 100,
    configuration: {
      title,
      fragment: {kind, category}
    }
  };
}
