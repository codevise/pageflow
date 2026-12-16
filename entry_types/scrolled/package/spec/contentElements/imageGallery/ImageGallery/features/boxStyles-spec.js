import React from 'react';

import {ImageGallery} from 'contentElements/imageGallery/ImageGallery';
import styles from 'contentElements/imageGallery/ImageGallery.module.css';

import {renderInContentElement} from 'pageflow-scrolled/testHelpers';
import 'support/fakeIntersectionObserver';

describe('ImageGallery box styles', () => {
  const seed = {
    imageFileUrlTemplates: {large: ':id_partition/image.webp'},
    imageFiles: [{id: 1, permaId: 100}]
  };

  it('sets box shadow clip margin custom property from configuration', () => {
    const {container} = renderInContentElement(
      <ImageGallery configuration={{items: [{id: 1, image: 100}], boxShadow: 'md'}}
                    contentElementId={1} />,
      {seed}
    );

    const wrapper = container.querySelector(`.${styles.wrapper}`);
    expect(wrapper.style.getPropertyValue('--content-element-box-shadow-clip-margin-bottom'))
      .toEqual('var(--theme-content-element-box-shadow-clip-margin-bottom-md, ' +
               'var(--theme-content-element-box-shadow-clip-margin-bottom))');
  });

  it('does not set box shadow clip margin custom property without box shadow', () => {
    const {container} = renderInContentElement(
      <ImageGallery configuration={{items: [{id: 1, image: 100}]}}
                    contentElementId={1} />,
      {seed}
    );

    const wrapper = container.querySelector(`.${styles.wrapper}`);
    expect(wrapper.style.getPropertyValue('--content-element-box-shadow-clip-margin-bottom'))
      .toEqual('');
  });
});
