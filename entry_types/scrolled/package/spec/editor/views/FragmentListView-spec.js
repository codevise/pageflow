import Marionette from 'backbone.marionette';

import {FragmentListView} from 'editor/views/FragmentListView';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';

import {renderBackboneView, useFakeTranslations} from 'pageflow/testHelpers';
import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('FragmentListView', () => {
  useFakeTranslations({
    'pageflow_scrolled.editor.fragment_list.all': 'All',
    'pageflow_scrolled.editor.fragment_list.uncategorized': 'Uncategorized',
    'pageflow_scrolled.editor.fragment_list.libraries': 'Libraries'
  });

  beforeEach(() => window.localStorage.clear());

  const CardView = Marionette.ItemView.extend({
    tagName: 'li',
    template: () => '',

    onRender() {
      this.el.textContent = `${this.options.prefix || ''}${this.model.get('title')}`;
      this.el.setAttribute('data-card', '');
    }
  });

  function library(id, title, chapters) {
    return {
      id,
      title,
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

  it('renders pill for all and for each library with fragments of kind', () => {
    const {getByRole} = renderList([
      library(1, 'Shared', [['Intro']]),
      library(2, 'Elements', [['Quote', {kind: 'contentElements'}]]),
      library(3, 'Election', [['Results']])
    ]);

    const pills = getByRole('group', {name: 'Libraries'}).querySelectorAll('button');

    expect([...pills].map(pill => pill.textContent)).toEqual(['All', 'Shared', 'Election']);
    expect(pills[0]).toHaveAttribute('aria-pressed', 'true');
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
    expect(getByRole('button', {name: 'All'})).toHaveAttribute('aria-pressed', 'false');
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

  it('falls back to all if remembered library has no fragments of kind', async () => {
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

  it('keeps remembered library when falling back to all', async () => {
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
});
