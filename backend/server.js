const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
require('dotenv').config();

const app = express();
app.use(cors());
app.use(express.json());

mongoose
  .connect(process.env.MONGO_URI)
  .then(() => console.log('Local MongoDB Connected!'))
  .catch((err) => console.error('MongoDB Error:', err));

const expenseSchema = new mongoose.Schema(
  {
    title: { type: String, required: true },
    amount: { type: Number, required: true },
    type: {
      type: String,
      enum: ['expense', 'income', 'loan'],
      default: 'expense',
    },
    category: { type: String, default: 'General' },
  },
  { timestamps: true }
);
const Expense = mongoose.model('Expense', expenseSchema);

// Get all records
app.get('/api/expenses', async (req, res) => {
  try {
    const expenses = await Expense.find().sort({ createdAt: -1 });
    res.json(expenses);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Add new record (Income or Expense)
app.post('/api/expenses', async (req, res) => {
  try {
    const { title, amount, type, category } = req.body;
    const newItem = new Expense({
      title,
      amount,
      type: type || 'expense',
      category: category || 'General',
    });
    const saved = await newItem.save();
    res.status(201).json(saved);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// Update (Edit) existing record
app.put('/api/expenses/:id', async (req, res) => {
  try {
    const { title, amount, type, category } = req.body;
    const updated = await Expense.findByIdAndUpdate(
      req.params.id,
      { title, amount, type, category },
      { new: true, runValidators: true }
    );
    if (!updated) return res.status(404).json({ error: 'Not found' });
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// Delete record
app.delete('/api/expenses/:id', async (req, res) => {
  try {
    await Expense.findByIdAndDelete(req.params.id);
    res.json({ message: 'Deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => console.log(`Server running on port ${PORT}`));