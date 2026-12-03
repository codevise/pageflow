import {groupedByCategory} from 'editor/collections/FragmentsCollection';
import {Fragment} from 'editor/models/Fragment';

describe('groupedByCategory', () => {
  it('groups fragments by category in alphabetical order', () => {
    const fragments = createFragments([
      {key: 'a', category: 'Quotes'},
      {key: 'b', category: 'Boxes'},
      {key: 'c', category: 'Quotes'}
    ]);

    const groups = groupedByCategory(fragments);

    expect(groups.map(group => group.category)).toEqual(['Boxes', 'Quotes']);
    expect(groups.map(group => group.fragments.map(fragment => fragment.id)))
      .toEqual([['b'], ['a', 'c']]);
  });

  it('sorts categories ignoring case', () => {
    const fragments = createFragments([
      {key: 'a', category: 'Quotes'},
      {key: 'b', category: 'boxes'}
    ]);

    expect(groupedByCategory(fragments).map(group => group.category))
      .toEqual(['boxes', 'Quotes']);
  });

  it('places fragments without category in last group', () => {
    const fragments = createFragments([
      {key: 'a'},
      {key: 'b', category: 'Quotes'},
      {key: 'c', category: 'Boxes'}
    ]);

    const groups = groupedByCategory(fragments);

    expect(groups.map(group => group.category)).toEqual(['Boxes', 'Quotes', null]);
    expect(groups[2].fragments.map(fragment => fragment.id)).toEqual(['a']);
  });

  it('returns empty array without fragments', () => {
    expect(groupedByCategory([])).toEqual([]);
  });
});

function createFragments(attributesList) {
  return attributesList.map(attributes => new Fragment(attributes));
}
