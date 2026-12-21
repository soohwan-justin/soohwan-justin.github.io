// MathJax draws symbols that browsers do not highlight like selected text.
const studyAnswers = document.querySelectorAll('.rl-study-answer');

document.addEventListener('selectionchange', () => {
    const selection = document.getSelection();
    for (const answer of studyAnswers) {
        const selected = selection && !selection.isCollapsed && selection.containsNode(answer, true);
        answer.classList.toggle('is-selected', Boolean(selected));
    }
});
