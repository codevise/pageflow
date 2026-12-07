import Marionette from 'backbone.marionette';

import {FragmentListView} from 'editor/views/FragmentListView';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';
import {EditFragmentDialogView} from 'editor/views/EditFragmentDialogView';

import {renderBackboneView, useFakeTranslations} from 'pageflow/testHelpers';
import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('FragmentListView', () => {
  useFakeTranslations({
    'pageflow_scrolled.editor.fragment_list.uncategorized': 'Uncategorized',
    'pageflow_scrolled.editor.fragment_list.libraries': 'Libraries',
    'pageflow_scrolled.editor.fragment_list.actions': 'Actions',
    'pageflow_scrolled.editor.fragment_list.edit': 'Edit...'
  });

  beforeEach(() => window.localStorage.clear());

  const CardView = Marionette.ItemView.extend({
    tagName: 'li',
    template: () => '<span data-title></span><div data-menu></div>',

    ui: {
      title: '[data-title]',
      menu: '[data-menu]'
    },

    onRender() {
      this.ui.title.text(`${this.options.prefix || ''}${this.model.get('title')}`);
      this.el.setAttribute('data-card', '');
    }
  });

  function library(id, title, chapters, attributes = {}) {
    return {
      id,
      title,
      ...attributes,
      collections: {
        chapters: chapters.map(([chapterTitle, fragment = {}], index) => ({
          id: id * 100 + index,
          permaId: id * 1000 + index,
          configuration: {title: chapterTitle, fragment}
        })),
        sections: [],
        contentElements: []
      }
    };
  }

  function renderList(libraries, options = {}) {
    const view = new FragmentListView({
      libraries: new FragmentLibrariesCollection(libraries),
      kind: 'sections',
      itemViewConstructor: CardView,
      blankSlateText: 'Nothing here',
      ...options
    });

    return {view, ...renderBackboneView(view), container: view.el};
  }

  function cardTexts(container) {
    return [...container.querySelectorAll('[data-card]')].map(el => el.textContent);
  }

  it('renders card per fragment of kind', () => {
    const {container} = renderList([
      library(1, 'Shared', [['Intro'], ['Quote', {kind: 'contentElements'}]])
    ]);

    expect(cardTexts(container)).toEqual(['Intro']);
  });

  it('passes item view options to cards', () => {
    const {container} = renderList([library(1, 'Shared', [['Intro']])],
                                   {itemViewOptions: {prefix: '> '}});

    expect(cardTexts(container)).toEqual(['> Intro']);
  });

  it('renders blank slate without fragments', () => {
    const {getByText} = renderList([library(1, 'Shared', [])]);

    expect(getByText('Nothing here')).toBeInTheDocument();
  });

  it('groups fragments under category headings', () => {
    const {getAllByRole} = renderList([
      library(1, 'Shared', [
        ['Intro', {category: 'Intros'}],
        ['Break', {category: 'Breaks'}],
        ['Other intro', {category: 'Intros'}]
      ])
    ]);

    expect(getAllByRole('heading').map(heading => heading.textContent))
      .toEqual(['Breaks', 'Intros']);
    expect(getAllByRole('list', {name: 'Intros'}).length).toEqual(1);
    expect(cardTexts(getAllByRole('list', {name: 'Intros'})[0]))
      .toEqual(['Intro', 'Other intro']);
  });

  it('renders uncategorized fragments under last heading', () => {
    const {getAllByRole} = renderList([
      library(1, 'Shared', [['Plain'], ['Intro', {category: 'Intros'}]])
    ]);

    expect(getAllByRole('heading').map(heading => heading.textContent))
      .toEqual(['Intros', 'Uncategorized']);
  });

  it('does not render headings if no fragment has category', () => {
    const {queryAllByRole} = renderList([library(1, 'Shared', [['Plain']])]);

    expect(queryAllByRole('heading')).toEqual([]);
  });

  it('merges categories of libraries', () => {
    const {getAllByRole} = renderList([
      library(1, 'Shared', [['Intro', {category: 'Intros'}]]),
      library(2, 'Election', [['Result intro', {category: 'Intros'}]])
    ]);

    expect(getAllByRole('heading').map(heading => heading.textContent)).toEqual(['Intros']);
    expect(cardTexts(getAllByRole('list', {name: 'Intros'})[0]))
      .toEqual(['Intro', 'Result intro']);
  });

  it('does not render pills if only one library has fragments of kind', () => {
    const {queryByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(2, 'Elements', [['Quote', {kind: 'contentElements'}]])
    ]);

    expect(queryByRole('group', {name: 'Libraries'})).toBeNull();
  });

  it('renders pill for each library with fragments of kind', () => {
    const {getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(2, 'Elements', [['Quote', {kind: 'contentElements'}]]),
      library(3, 'Election', [['Results']])
    ]);

    const pills = getByRole('group', {name: 'Libraries'}).querySelectorAll('button');

    expect([...pills].map(pill => pill.textContent)).toEqual(['Shared', 'Election']);
    expect([...pills].map(pill => pill.getAttribute('aria-pressed'))).toEqual(['false', 'false']);
  });

  it('supports pills class name', () => {
    const {getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ], {pillsClassName: 'custom'});

    expect(getByRole('group', {name: 'Libraries'})).toHaveClass('custom');
  });

  it('filters fragments by library when pill is clicked', async () => {
    const user = userEvent.setup();
    const {container, getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ]);

    await user.click(getByRole('button', {name: 'Election'}));

    expect(cardTexts(container)).toEqual(['Results']);
    expect(getByRole('button', {name: 'Election'})).toHaveAttribute('aria-pressed', 'true');
    expect(getByRole('button', {name: 'Shared'})).toHaveAttribute('aria-pressed', 'false');
  });

  it('switches library when other pill is clicked', async () => {
    const user = userEvent.setup();
    const {container, getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ]);

    await user.click(getByRole('button', {name: 'Election'}));
    await user.click(getByRole('button', {name: 'Shared'}));

    expect(cardTexts(container)).toEqual(['Intro']);
    expect(getByRole('button', {name: 'Election'})).toHaveAttribute('aria-pressed', 'false');
  });

  it('clears filter when active pill is clicked', async () => {
    const user = userEvent.setup();
    const {container, getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ]);

    await user.click(getByRole('button', {name: 'Election'}));
    await user.click(getByRole('button', {name: 'Election'}));

    expect(cardTexts(container)).toEqual(['Intro', 'Results']);
    expect(getByRole('button', {name: 'Election'})).toHaveAttribute('aria-pressed', 'false');
  });

  it('remembers cleared filter', async () => {
    const user = userEvent.setup();
    const libraries = [
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ];
    const {view, getByRole} = renderList(libraries);

    await user.click(getByRole('button', {name: 'Election'}));
    await user.click(getByRole('button', {name: 'Election'}));
    view.close();
    const {container} = renderList(libraries);

    expect(cardTexts(container)).toEqual(['Intro', 'Results']);
  });

  it('remembers selected library', async () => {
    const user = userEvent.setup();
    const libraries = [
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ];
    const {view, getByRole} = renderList(libraries);

    await user.click(getByRole('button', {name: 'Election'}));
    view.close();
    const {container} = renderList(libraries);

    expect(cardTexts(container)).toEqual(['Results']);
  });

  it('shows fragments of all libraries if remembered library has no fragments of kind', async () => {
    const user = userEvent.setup();
    const {view, getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ]);

    await user.click(getByRole('button', {name: 'Election'}));
    view.close();
    const {container} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(4, 'Other', [['Outro']])
    ]);

    expect(cardTexts(container)).toEqual(['Intro', 'Outro']);
  });

  it('keeps remembered library when showing fragments of all libraries', async () => {
    const user = userEvent.setup();
    const libraries = [
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ];
    const {view, getByRole} = renderList(libraries);

    await user.click(getByRole('button', {name: 'Election'}));
    view.close();
    renderList([library(1, 'Shared', [['Intro']])]).view.close();
    const {container} = renderList(libraries);

    expect(cardTexts(container)).toEqual(['Results']);
  });

  it('exposes displayed fragments in display order', () => {
    const {view} = renderList([
      library(1, 'Shared', [['Plain'], ['Intro', {category: 'Intros'}]])
    ]);

    expect(view.displayedFragments().map(fragment => fragment.get('title')))
      .toEqual(['Intro', 'Plain']);
  });

  it('triggers filter event with displayed fragments when pill is clicked', async () => {
    const user = userEvent.setup();
    const {view, getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(3, 'Election', [['Results']])
    ]);
    const listener = jest.fn();
    view.on('filter', listener);

    await user.click(getByRole('button', {name: 'Election'}));

    expect(listener.mock.calls[0][0].map(fragment => fragment.get('title')))
      .toEqual(['Results']);
  });

  describe('fragment menu', () => {
    afterEach(() => {
      jest.restoreAllMocks();
    });

    it('is rendered for fragments of libraries user may update', () => {
      const {queryAllByRole} = renderList([
        library(1, 'Shared', [['Intro'], ['Outro']], {canUpdate: true}),
        library(2, 'Other', [['Other']])
      ]);

      expect(queryAllByRole('button', {name: 'Actions'})).toHaveLength(2);
    });

    it('opens edit dialog for fragment', async () => {
      const user = userEvent.setup();
      const show = jest.spyOn(EditFragmentDialogView, 'show').mockImplementation(() => {});
      const {view, getByRole} = renderList([
        library(1, 'Shared', [['Intro']], {canUpdate: true})
      ]);

      await user.click(getByRole('button', {name: 'Actions'}));
      await user.click(getByRole('link', {name: 'Edit...'}));

      expect(show).toHaveBeenCalledWith({
        fragment: expect.objectContaining({attributes: expect.objectContaining({title: 'Intro'})}),
        libraries: view.options.libraries
      });
    });
  });

  it('renders fragments added when libraries are fetched again', () => {
    const {view, container} = renderList([library(1, 'Shared', [['Intro']])]);
    const libraries = view.options.libraries;

    libraries.set([library(1, 'Shared', [['Intro'], ['Outro']])]);
    libraries.trigger('sync', libraries);

    expect(cardTexts(container)).toEqual(['Intro', 'Outro']);
  });

  it('renders pills for libraries added when libraries are fetched again', () => {
    const {view, getByRole} = renderList([library(1, 'Shared', [['Intro']])]);
    const libraries = view.options.libraries;

    libraries.set([library(1, 'Shared', [['Intro']]), library(2, 'Other', [['Other']])]);
    libraries.trigger('sync', libraries);

    expect(getByRole('button', {name: 'Other'})).toBeInTheDocument();
  });

  it('regroups when fragment of library added by refetch changes', () => {
    const {view, container} = renderList([library(1, 'Shared', [['Intro']])]);
    const libraries = view.options.libraries;

    libraries.set([library(1, 'Shared', [['Intro']]), library(2, 'Other', [['Other']])]);
    libraries.trigger('sync', libraries);
    libraries.get(2).fragments.first().set('title', 'Renamed');

    expect(cardTexts(container)).toEqual(['Intro', 'Renamed']);
  });

  it('keeps cards when libraries are fetched again without changes', () => {
    const {view, container} = renderList([library(1, 'Shared', [['Intro']])]);
    const libraries = view.options.libraries;
    const card = container.querySelector('[data-card]');

    libraries.set([library(1, 'Shared', [['Intro']])]);
    libraries.trigger('sync', libraries);

    expect(container.querySelector('[data-card]')).toBe(card);
  });

  it('re-renders cards when content of fragment changes', () => {
    const {view, container} = renderList([library(1, 'Shared', [['Intro']])]);
    const libraries = view.options.libraries;
    const card = container.querySelector('[data-card]');
    const changed = library(1, 'Shared', [['Intro']]);
    changed.collections.sections = [{id: 1, permaId: 10, chapterId: 100, configuration: {}}];

    libraries.set([changed]);

    expect(container.querySelector('[data-card]')).not.toBe(card);
  });

  it('triggers single filter event per fragment change after libraries were added', () => {
    const {view} = renderList([library(1, 'Shared', [['Intro']])]);
    const libraries = view.options.libraries;
    const listener = jest.fn();

    libraries.add(library(2, 'Other', [['Other']]));
    view.on('filter', listener);
    libraries.fragments()[0].set('title', 'Renamed');

    expect(listener).toHaveBeenCalledTimes(1);
  });

  it('ignores fragments of libraries removed when libraries are fetched again', () => {
    const {view} = renderList([library(1, 'Shared', [['Intro']]), library(2, 'Other', [['Other']])]);
    const libraries = view.options.libraries;
    const removedLibrary = libraries.get(2);
    const listener = jest.fn();

    libraries.set([library(1, 'Shared', [['Intro']])]);
    view.on('filter', listener);
    removedLibrary.fragments.first().set('title', 'Renamed');

    expect(listener).not.toHaveBeenCalled();
  });

  it('regroups fragments when category of fragment changes', () => {
    const {view, container, getAllByRole} = renderList([
      library(1, 'Shared', [['Intro', {category: 'Intros'}], ['Outro', {category: 'Outros'}]])
    ]);

    view.options.libraries.fragments().at(-1).set('category', 'Intros');

    expect(getAllByRole('heading').map(heading => heading.textContent)).toEqual(['Intros']);
    expect(cardTexts(container)).toEqual(['Intro', 'Outro']);
  });

  it('keeps selected library when fragment changes', async () => {
    const user = userEvent.setup();
    const {view, container, getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(2, 'Other', [['Other']])
    ]);

    await user.click(getByRole('button', {name: 'Other'}));
    view.options.libraries.fragments().at(-1).set('title', 'Renamed');

    expect(cardTexts(container)).toEqual(['Renamed']);
  });

  it('triggers filter event when fragment changes', () => {
    const {view} = renderList([library(1, 'Shared', [['Intro']])]);
    const listener = jest.fn();

    view.on('filter', listener);
    view.options.libraries.fragments()[0].set('title', 'Renamed');

    expect(listener).toHaveBeenCalledWith([
      expect.objectContaining({attributes: expect.objectContaining({title: 'Renamed'})})
    ]);
  });
});
