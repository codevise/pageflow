import Backbone from 'backbone';

import {StorylineItemView} from 'editor/views/StorylineItemView';

import {useEditorGlobals, useFakeXhr} from 'support';
import {screen} from '@testing-library/dom';
import userEvent from '@testing-library/user-event';
import {useFakeTranslations, renderBackboneView as render} from 'pageflow/testHelpers';
import '@testing-library/jest-dom/extend-expect';

describe('StorylineItemView', () => {
  useFakeXhr();

  useFakeTranslations({
    'pageflow_scrolled.editor.storyline_item.add_chapter': 'New chapter',
    'pageflow_scrolled.editor.storyline_item.add_fragment': 'New fragment',
    'pageflow_scrolled.editor.storyline_item.add_sections_fragment': 'Section fragment',
    'pageflow_scrolled.editor.storyline_item.add_content_elements_fragment': 'Element fragment'
  });

  const {createEntry} = useEditorGlobals();

  afterEach(() => {
    jest.restoreAllMocks();
  });

  function renderStoryline({entryAttributes} = {}) {
    const entry = createEntry({
      entryAttributes,
      storylines: [{id: 10, role: 'main'}],
      chapters: []
    });
    const storyline = entry.storylines.main();

    render(new StorylineItemView({
      entry,
      model: storyline,
      viewModel: new Backbone.Model()
    }));

    return storyline;
  }

  it('renders add chapter link', () => {
    renderStoryline();

    expect(screen.getByRole('link', {name: 'New chapter'})).toBeInTheDocument();
    expect(screen.queryByRole('button', {name: 'New fragment'})).toBeNull();
  });

  describe('in fragment library', () => {
    it('renders new fragment button instead of add chapter link', () => {
      renderStoryline({entryAttributes: {fragment_library: 'shared'}});

      expect(screen.getByRole('button', {name: 'New fragment'})).toBeInTheDocument();
      expect(screen.queryByRole('link', {name: 'New chapter'})).toBeNull();
    });

    it('adds chapter when section fragment menu item is selected', async () => {
      const user = userEvent.setup();
      const storyline = renderStoryline({entryAttributes: {fragment_library: 'shared'}});
      const addChapter = jest.spyOn(storyline, 'addChapter').mockImplementation(() => {});

      await user.click(screen.getByRole('button', {name: 'New fragment'}));
      await user.click(screen.getByRole('link', {name: 'Section fragment'}));

      expect(addChapter).toHaveBeenCalledWith();
    });

    it('adds content elements fragment chapter when element fragment menu item is selected',
       async () => {
         const user = userEvent.setup();
         const storyline = renderStoryline({entryAttributes: {fragment_library: 'shared'}});
         const addChapter = jest.spyOn(storyline, 'addChapter').mockImplementation(() => {});

         await user.click(screen.getByRole('button', {name: 'New fragment'}));
         await user.click(screen.getByRole('link', {name: 'Element fragment'}));

         expect(addChapter).toHaveBeenCalledWith(
           {configuration: {fragment: {kind: 'contentElements'}}},
           expect.anything()
         );
       });

    it('adds section to element fragment once chapter has been created', async () => {
      const user = userEvent.setup();
      const storyline = renderStoryline({entryAttributes: {fragment_library: 'shared'}});
      const addChapter = jest.spyOn(storyline, 'addChapter').mockImplementation(() => {});
      const chapter = {addSection: jest.fn()};

      await user.click(screen.getByRole('button', {name: 'New fragment'}));
      await user.click(screen.getByRole('link', {name: 'Element fragment'}));
      addChapter.mock.calls[0][1].success(chapter);

      expect(chapter.addSection).toHaveBeenCalledWith({});
    });
  });
});
