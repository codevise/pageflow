import Backbone from 'backbone';
import '@testing-library/jest-dom/extend-expect';
import userEvent from '@testing-library/user-event';

import {TextInputView} from 'pageflow/ui';

describe('pageflow.TextInputView', () => {
  it('supports disabled option', () => {
    var model = new Backbone.Model({});
    var textInputView = new TextInputView({
      model: model,
      propertyName: 'name',
      disabled: true
    });

    textInputView.render();
    var input = textInputView.$el.find('input');

    expect(input).toHaveAttr('disabled', 'disabled');
  });

  it('supports placeholder text', () => {
    var model = new Backbone.Model({});
    var textInputView = new TextInputView({
      model: model,
      propertyName: 'name',
      placeholder: 'Default'
    });

    textInputView.render();
    var input = textInputView.$el.find('input');

    expect(input).toHaveAttr('placeholder', 'Default');
  });

  it('supports hiding placeholder when disabled via binding', () => {
    var model = new Backbone.Model({disabled: false});
    var textInputView = new TextInputView({
      model: model,
      propertyName: 'name',
      placeholder: 'Default',
      hidePlaceholderIfDisabled: true,
      disabledBinding: 'disabled'
    });

    textInputView.render();
    var input = textInputView.$el.find('input');

    expect(input).toHaveAttr('placeholder', 'Default');
    model.set('disabled', true);
    expect(input).toHaveAttr('placeholder', '');
  });

  it('supports placeholder as function', () => {
    var model = new Backbone.Model({other: 'otherValue'});
    var textInputView = new TextInputView({
      model: model,
      propertyName: 'name',
      placeholder: function(m) {
        return m.get('other');
      }
    });

    textInputView.render();
    var input = textInputView.$el.find('input');

    expect(input).toHaveAttr('placeholder', 'otherValue');
  });

  it(
    'updates placeholder when placeholderBinding attribute changes',
    () => {
      var model = new Backbone.Model({other: 'old'});
      var textInputView = new TextInputView({
        model: model,
        propertyName: 'name',
        placeholder: function(m) {
          return m.get('other');
        },
        placeholderBinding: 'other'
      });

      textInputView.render();
      var input = textInputView.$el.find('input');
      model.set('other', 'new');

      expect(input).toHaveAttr('placeholder', 'new');
    }
  );

  it('supports reading placeholder from other model', () => {
    var placeholderModel = new Backbone.Model({name: 'otherValue'});
    var model = new Backbone.Model({});
    var textInputView = new TextInputView({
      model: model,
      propertyName: 'name',
      placeholderModel: placeholderModel
    });

    textInputView.render();
    var input = textInputView.$el.find('input');

    expect(input).toHaveAttr('placeholder', 'otherValue');
  });

  it('updates placeholder when attribute of other model changes', () => {
    var placeholderModel = new Backbone.Model({name: 'old'});
    var model = new Backbone.Model({});
    var textInputView = new TextInputView({
      model: model,
      propertyName: 'name',
      placeholderModel: placeholderModel
    });

    textInputView.render();
    var input = textInputView.$el.find('input');
    placeholderModel.set('name', 'new');

    expect(input).toHaveAttr('placeholder', 'new');
  });

  describe('max length validation', () => {
    describe('for existing data exceeding specified maxLength', () => {
      it('skips validation', () => {
        var legacyTitle = new Array(300).join();
        var model = new Backbone.Model({title: legacyTitle});
        var textInputView = new TextInputView({
          model: model,
          propertyName: 'title'
        });

        textInputView.render();

        expect(textInputView.$el.hasClass('invalid')).toBe(false);
      });
    });

    describe('for new entries and data shorter than specified maxLength', () => {
      it('validates maximum character count with maxLength option', () => {
        var model = new Backbone.Model({});
        var textInputView = new TextInputView({
          model: model,
          propertyName: 'title'
        });

        textInputView.render();

        var input = textInputView.$el.find('input');
        input.val(new Array(300).join());
        input.trigger('change');

        expect(textInputView.$el.hasClass('invalid')).toBe(true);
      });
    });
  });

  it('saves value when enter is pressed before form is submitted', async () => {
    const user = userEvent.setup();
    const model = new Backbone.Model({});
    const textInputView = new TextInputView({model, propertyName: 'name'});
    const form = document.createElement('form');
    let submittedName;

    form.addEventListener('submit', event => {
      event.preventDefault();
      submittedName = model.get('name');
    });
    form.appendChild(textInputView.render().el);
    document.body.appendChild(form);

    await user.type(textInputView.ui.input[0], 'Intro{Enter}');
    form.remove();

    expect(submittedName).toEqual('Intro');
  });

  describe('#focus', () => {
    it('focuses input', () => {
      const textInputView = new TextInputView({
        model: new Backbone.Model({}),
        propertyName: 'name'
      });
      document.body.appendChild(textInputView.render().el);

      textInputView.focus();

      expect(textInputView.ui.input[0]).toHaveFocus();
      textInputView.$el.remove();
    });

    it('supports selecting text', () => {
      const textInputView = new TextInputView({
        model: new Backbone.Model({name: 'Intro'}),
        propertyName: 'name'
      });
      document.body.appendChild(textInputView.render().el);

      textInputView.focus({select: true});

      const input = textInputView.ui.input[0];
      expect(input).toHaveFocus();
      expect([input.selectionStart, input.selectionEnd]).toEqual([0, 5]);
      textInputView.$el.remove();
    });
  });
});
