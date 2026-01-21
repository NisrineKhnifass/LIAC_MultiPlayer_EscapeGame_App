// État global de l'application
let questions = [];
let currentQuestionIndex = 0;
let score = 0;
let selectedChoiceIndex = null;

// Éléments DOM
const loadingMessage = document.getElementById('loadingMessage');
const errorMessage = document.getElementById('errorMessage');
const quizContainer = document.getElementById('quizContainer');
const scoreContainer = document.getElementById('scoreContainer');
const questionNumber = document.getElementById('questionNumber');
const questionText = document.getElementById('questionText');
const choicesContainer = document.getElementById('choicesContainer');
const validateBtn = document.getElementById('validateBtn');
const restartBtn = document.getElementById('restartBtn');
const progressFill = document.getElementById('progressFill');
const finalScore = document.getElementById('finalScore');

// Charger les questions depuis le JSON
async function loadQuestions() {
    try {
        const response = await fetch('questions.json');
        
        if (!response.ok) {
            throw new Error(`Erreur HTTP: ${response.status}`);
        }
        
        questions = await response.json();
        
        if (!questions || questions.length === 0) {
            throw new Error('Aucune question trouvée dans le fichier JSON');
        }
        
        // Cacher le message de chargement et afficher le quiz
        loadingMessage.classList.add('hidden');
        quizContainer.classList.remove('hidden');
        
        // Afficher la première question
        displayQuestion();
        updateProgress();
        
    } catch (error) {
        console.error('Erreur lors du chargement des questions:', error);
        loadingMessage.classList.add('hidden');
        errorMessage.textContent = `Erreur: ${error.message}. Assurez-vous que le fichier questions.json est accessible.`;
        errorMessage.classList.remove('hidden');
    }
}

// Afficher une question
function displayQuestion() {
    const question = questions[currentQuestionIndex];
    
    // Réinitialiser la sélection
    selectedChoiceIndex = null;
    validateBtn.disabled = true;
    
    // Afficher le numéro et le texte de la question
    questionNumber.textContent = `Question ${currentQuestionIndex + 1}/${questions.length}`;
    questionText.textContent = question.text;
    
    // Créer les choix
    choicesContainer.innerHTML = '';
    question.choices.forEach((choice, index) => {
        const choiceElement = document.createElement('div');
        choiceElement.className = 'choice';
        choiceElement.textContent = choice;
        choiceElement.dataset.index = index;
        
        choiceElement.addEventListener('click', () => selectChoice(index));
        
        choicesContainer.appendChild(choiceElement);
    });
}

// Sélectionner un choix
function selectChoice(index) {
    selectedChoiceIndex = index;
    
    // Retirer la classe 'selected' de tous les choix
    document.querySelectorAll('.choice').forEach(choice => {
        choice.classList.remove('selected');
    });
    
    // Ajouter la classe 'selected' au choix sélectionné
    const choices = document.querySelectorAll('.choice');
    choices[index].classList.add('selected');
    
    // Activer le bouton de validation
    validateBtn.disabled = false;
}

// Valider la réponse
function validateAnswer() {
    if (selectedChoiceIndex === null) return;
    
    const question = questions[currentQuestionIndex];
    const choices = document.querySelectorAll('.choice');
    const isCorrect = selectedChoiceIndex === question.correctIndex;
    
    // Désactiver tous les choix
    choices.forEach(choice => {
        choice.classList.add('disabled');
        choice.style.pointerEvents = 'none';
    });
    
    // Marquer la bonne réponse
    choices[question.correctIndex].classList.add('correct');
    
    // Marquer la mauvaise réponse si elle est différente
    if (!isCorrect) {
        choices[selectedChoiceIndex].classList.add('incorrect');
    } else {
        score++;
    }
    
    // Changer le texte du bouton
    validateBtn.textContent = currentQuestionIndex < questions.length - 1 ? 'Question suivante' : 'Voir le score';
    
    // Changer l'action du bouton
    validateBtn.onclick = nextQuestion;
}

// Passer à la question suivante ou afficher le score
function nextQuestion() {
    currentQuestionIndex++;
    
    if (currentQuestionIndex < questions.length) {
        // Il reste des questions
        displayQuestion();
        updateProgress();
        
        // Réinitialiser le bouton
        validateBtn.textContent = 'Valider';
        validateBtn.onclick = validateAnswer;
    } else {
        // Quiz terminé
        showScore();
    }
}

// Mettre à jour la barre de progression
function updateProgress() {
    const progress = ((currentQuestionIndex + 1) / questions.length) * 100;
    progressFill.style.width = `${progress}%`;
}

// Afficher le score final
function showScore() {
    quizContainer.classList.add('hidden');
    scoreContainer.classList.remove('hidden');
    
    const percentage = Math.round((score / questions.length) * 100);
    finalScore.textContent = `${score}/${questions.length} (${percentage}%)`;
}

// Recommencer le quiz
function restartQuiz() {
    currentQuestionIndex = 0;
    score = 0;
    selectedChoiceIndex = null;
    
    scoreContainer.classList.add('hidden');
    quizContainer.classList.remove('hidden');
    
    displayQuestion();
    updateProgress();
    
    validateBtn.textContent = 'Valider';
    validateBtn.onclick = validateAnswer;
}

// Event listeners
validateBtn.addEventListener('click', validateAnswer);
restartBtn.addEventListener('click', restartQuiz);

// Charger les questions au démarrage
loadQuestions();