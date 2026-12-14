jQuery(function($) {
  $('.dropdown_menu').each(function() {
    var menu = $(this);

    menu.find('.dropdown_menu_button').on('click', function() {
      $('.dropdown_menu').not(menu).aaDropdownMenu('close');
    });
  });
});
