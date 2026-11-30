import I18n from 'i18n-js';
import Marionette from 'backbone.marionette';

import {getLocalStorage} from 'pageflow/editor';
import {cssModulesUtils} from 'pageflow/ui';

import {groupedByCategory} from '../collections/FragmentsCollection';
import styles from './FragmentListView.module.css';

const selectedLibraryStorageKey = 'pageflow.scrolled.fragmentLibrary.selectedLibrary';

const t = key => I18n.t(`pageflow_scrolled.editor.fragment_list.${key}`);

export const FragmentListView = Marionette.ItemView.extend({
  template: () => `
    <div class="${styles.pills}" role="group" aria-label="${t('libraries')}"></div>
  `,

  ui: cssModulesUtils.ui(styles, 'pills'),

  events: cssModulesUtils.events(styles, {
    'click pill': function(event) {
      const libraryId = event.currentTarget.getAttribute('data-library-id');

      getLocalStorage()?.setItem(selectedLibraryStorageKey, libraryId);
      this.selectLibrary(libraryId);
    }
  }),

  onRender() {
    const libraries = this.librariesWithFragments();

    this.ui.pills.prop('hidden', libraries.length < 2);
    this.ui.pills.append([
      pill({id: '', title: t('all')}),
      ...libraries.map(library => pill({id: String(library.id), title: library.get('title')}))
    ]);

    const storedLibraryId = getLocalStorage()?.getItem(selectedLibraryStorageKey) || '';

    this.selectLibrary(libraries.some(library => String(library.id) === storedLibraryId) ?
                       storedLibraryId :
                       '');
  },

  librariesWithFragments() {
    const {libraries, kind} = this.options;

    return libraries.filter(library =>
      libraries.fragments({kind, libraryId: library.id}).length
    );
  },

  displayedFragments() {
    return groupedByCategory(this.fragments).flatMap(group => group.fragments);
  },

  selectLibrary(libraryId) {
    this.ui.pills.find('button').each(function() {
      this.setAttribute('aria-pressed', this.getAttribute('data-library-id') === libraryId);
    });

    this.fragments = this.options.libraries.fragments({
      kind: this.options.kind,
      libraryId: libraryId ? Number(libraryId) : undefined
    });

    this.groupsView?.close();
    this.groupsView = this.subview(new GroupsView({
      ...this.options,
      fragments: this.fragments
    }));
    this.$el.append(this.groupsView.el);

    this.trigger('filter', this.displayedFragments());
  }
});

const GroupsView = Marionette.ItemView.extend({
  template: () => '',

  onRender() {
    const groups = groupedByCategory(this.options.fragments);
    const withHeadings = groups.some(group => group.category);

    if (!groups.length) {
      this.$el.append(
        `<p class="${styles.blankSlate}">${this.options.blankSlateText || ''}</p>`
      );
    }

    groups.forEach(({category, fragments}) => {
      const label = category || t('uncategorized');
      const list = document.createElement('ul');

      list.className = this.options.listClassName || '';

      if (withHeadings) {
        const heading = document.createElement('h3');
        heading.className = styles.heading;
        heading.textContent = label;
        list.setAttribute('aria-label', label);
        this.el.appendChild(heading);
      }

      this.el.appendChild(list);

      fragments.forEach(fragment =>
        this.appendSubview(new this.options.itemViewConstructor({
          ...this.options.itemViewOptions,
          model: fragment
        }), {to: list})
      );
    });
  }
});

function pill({id, title}) {
  const button = document.createElement('button');

  button.type = 'button';
  button.className = styles.pill;
  button.textContent = title;
  button.setAttribute('data-library-id', id);

  return button;
}
