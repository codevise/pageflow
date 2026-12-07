import {threadNotifies} from './notifications';
import {unreadActivity} from './unreadActivity';

export function watchNotifyingComments({entry, session}) {
  function update() {
    entry.set('hasNotifyingComments', hasNotifyingComments(session.state));
  }

  session.on('reset', update);
  session.on('change:thread', update);
  session.on('change:reads', update);

  update();
}

function hasNotifyingComments(state) {
  if (!state) {
    return false;
  }

  const {currentUser, commentThreads, commentThreadReads = {}} = state;

  return commentThreads.some(
    thread => threadNotifies(thread, currentUser) &&
              unreadActivity(thread, {
                currentUser,
                readAt: commentThreadReads[thread.permaId]
              }).length > 0
  );
}
