import  'widgets/excursionSheet';

import {renderEntry, usePageObjects} from 'support/pageObjects';
import {useSectionMatchers} from 'support/matchers';
import {changeLocationHash} from 'support/changeLocationHash';
import 'support/viewTimelineStub';
import 'support/animateStub';
import '@testing-library/jest-dom/extend-expect'
import {act} from '@testing-library/react';

describe('transitions', () => {
  usePageObjects();
  useSectionMatchers();

  it('applies foreground-above and foreground-below classes when scrolling middle section into view', () => {
    const {getSectionByPermaId} = renderEntry({
      seed: {
        sections: [
          {
            permaId: 1,
            configuration: {
              transition: 'fade',
              fullHeight: true
            }
          },
          {
            permaId: 2,
            configuration: {
              transition: 'fade',
              fullHeight: true
            }
          },
          {
            permaId: 3,
            configuration: {
              transition: 'fade',
              fullHeight: true
            }
          }
        ]
      }
    });

    getSectionByPermaId(2).simulateScrollingIntoView();

    expect(getSectionByPermaId(1)).toHaveFadedOutForeground();
    expect(getSectionByPermaId(2)).not.toHaveFadedOutForeground();
    expect(getSectionByPermaId(3)).toHaveFadedOutForeground();
  });

  it('fades foreground for sections with fade transition in excursions', () => {
    const {getSectionByPermaId} = renderEntry({
      seed: {
        widgets: [{
          typeName: 'excursionSheet',
          role: 'excursion'
        }],
        storylines: [
          {
            id: 1,
            role: 'main'
          },
          {
            id: 2
          }
        ],
        chapters: [
          {
            id: 1,
            storylineId: 2,
            configuration: {
              title: 'some-excursion',
              customTitle: 'Some title'
            }
          }
        ],
        sections: [
          {
            permaId: 1,
            chapterId: 1,
            configuration: {
              transition: 'fade',
              fullHeight: true
            }
          },
          {
            permaId: 2,
            chapterId: 1,
            configuration: {
              transition: 'fade',
              fullHeight: true
            }
          },
          {
            permaId: 3,
            chapterId: 1,
            configuration: {
              transition: 'fade',
              fullHeight: true
            }
          }
        ]
      }
    });

    act(() => changeLocationHash('#some-excursion'));
    getSectionByPermaId(2).simulateScrollingIntoView();

    expect(getSectionByPermaId(1)).toHaveFadedOutForeground();
    expect(getSectionByPermaId(2)).not.toHaveFadedOutForeground();
    expect(getSectionByPermaId(3)).toHaveFadedOutForeground();
  });

  it('treats sections without transition like sections with scroll transition', () => {
    const {getSectionByPermaId} = renderEntry({
      seed: {
        sections: [
          {
            permaId: 1,
            configuration: {
              transition: 'fade',
              fullHeight: true
            }
          },
          {
            permaId: 2,
            configuration: {
              transition: undefined,
              fullHeight: true
            }
          }
        ]
      }
    });

    getSectionByPermaId(1).simulateScrollingIntoView();

    expect(getSectionByPermaId(2)).not.toHaveFadedOutForeground();
  });
});
