import I18n from 'i18n-js';
import Backbone from 'backbone';
import Marionette from 'backbone.marionette';

import {getLocalStorage} from 'pageflow/editor';
import {DropDownButtonView, cssModulesUtils} from 'pageflow/ui';

import {groupedByCategory} from '../collections/FragmentsCollection';
import {EditFragmentDialogView} from './EditFragmentDialogView';
import styles from './FragmentListView.module.css';
import icons from './icons.module.css';

const selectedLibraryStorageKey = 'pageflow.scrolled.fragmentLibrary.selectedLibrary';

const t = key => I18n.t(`pageflow_scrolled.editor.fragment_list.${key}`);

export const FragmentListView = Marionette.ItemView.extend({
  template: () => `
    <div class="${styles.pills}" role="group" aria-label="${t('libraries')}"></div>
  `,

  ui: cssModulesUtils.ui(styles, 'pills'),

  events: cssModulesUtils.events(styles, {
    'click pill': function(event) {
      const pillLibraryId = event.currentTarget.getAttribute('data-library-id');
      const libraryId = pillLibraryId === this.libraryId ? '' : pillLibraryId;

      getLocalStorage()?.setItem(selectedLibraryStorageKey, libraryId);
      this.selectLibrary(libraryId);
    }
  }),

  initialize() {
    this.listenTo(this.options.libraries, 'add remove change:title', this.render);
    this.listenTo(this.options.libraries, 'remove',
                  library => this.stopListening(library.fragments));
  },

  onRender() {
    const libraries = this.librariesWithFragments();

    this.ui.pills.prop('hidden', libraries.length < 2);
    this.ui.pills.addClass(this.options.pillsClassName || '');
    this.ui.pills.append(
      libraries.map(library => pill({id: String(library.id), title: library.get('title')}))
    );

    const storedLibraryId = getLocalStorage()?.getItem(selectedLibraryStorageKey) || '';

    this.selectLibrary(libraries.some(library => String(library.id) === storedLibraryId) ?
                       storedLibraryId :
                       '');

    this.options.libraries.each(library => {
      this.stopListening(library.fragments);
      this.listenTo(library.fragments, 'add remove', this.render);
      this.listenTo(library.fragments, 'change:title change:category change:collections',
                    () => this.selectLibrary(this.libraryId));
    });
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
    this.libraryId = libraryId;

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

      fragments.forEach(fragment => {
        const itemView = this.subview(new this.options.itemViewConstructor({
          ...this.options.itemViewOptions,
          model: fragment
        }));

        list.appendChild(itemView.el);

        if (fragment.library.get('canUpdate')) {
          this.appendMenu(itemView, fragment);
        }
      });
    });
  },

  appendMenu(itemView, fragment) {
    const menuView = this.subview(new DropDownButtonView({
      items: new Backbone.Collection([
        new EditMenuItem({label: t('edit')}, {
          fragment,
          libraries: this.options.libraries
        })
      ]),
      title: t('actions'),
      alignMenu: 'right',
      ellipsisIcon: true,
      borderless: true,
      openOnClick: true
    }));

    menuView.el.classList.add(styles.menu);
    itemView.el.classList.add(styles.itemWithMenu);
    itemView.ui.menu.append(menuView.el);
  }
});

const EditMenuItem = Backbone.Model.extend({
  initialize(attributes, {fragment, libraries}) {
    this.fragment = fragment;
    this.libraries = libraries;
  },

  selected() {
    EditFragmentDialogView.show({fragment: this.fragment, libraries: this.libraries});
  }
});

function pill({id, title}) {
  const button = document.createElement('button');

  button.type = 'button';
  button.className = styles.pill;
  button.textContent = title;
  button.setAttribute('data-library-id', id);

  const removeIndicator = document.createElement('span');
  removeIndicator.className = `${styles.remove} ${icons.cancel}`;
  removeIndicator.setAttribute('aria-hidden', 'true');
  button.appendChild(removeIndicator);

  return button;
}
