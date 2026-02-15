const express = require('express');
const cors = require('cors');
const questionsRouter = require('./routes/questions');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());

// Routes
app.use('/questions', questionsRouter);

// Health check
app.get('/', (req, res) => {
  res.json({ message: 'Escape Game API - Running' });
});

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});