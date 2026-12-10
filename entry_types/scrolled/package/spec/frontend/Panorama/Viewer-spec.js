import React from 'react';
import '@testing-library/jest-dom/extend-expect'
import {PanoViewer} from '@egjs/view360';
import {useFakeTranslations} from 'pageflow/testHelpers';

import {renderInContentElement} from 'support';

import Viewer from 'frontend/Panorama/Viewer';
import {useFile} from 'entryState';

describe('Panorama Viewer', () => {
  useFakeTranslations({
    'pageflow_scrolled.public.panorama_not_supported': '360° images not supported'
  });

  afterEach(() => {
    jest.restoreAllMocks();
  });

  it('renders message if 360° images are not supported', () => {
    jest.spyOn(PanoViewer, 'isSupported').mockReturnValue(false);

    const {getByText} = renderInContentElement(
      () => <Viewer imageFile={useFile({collectionName: 'imageFiles', permaId: 100})} />,
      {
        seed: {
          imageFileUrlTemplates: {ultra: ':id_partition/ultra/image.jpg'},
          imageFiles: [{id: 1, permaId: 100}]
        }
      }
    );

    expect(getByText('360° images not supported')).toBeInTheDocument();
  });
});
