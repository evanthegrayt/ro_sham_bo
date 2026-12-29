require_relative "ro_sham_bo/version"

# A match of rock, paper, scissors between the user and the computer.
# Each decisive round awards one point. Draws extend the match.
#
#   require "ro_sham_bo"
#   game = RoShamBo.new(rounds: 5)
#   until game.over?
#     game.play(:rock)
#     p [game.computer_choice, game.round_winner, game.score]
#   end
#   p game.winner
class RoShamBo
  # Look up an outcome from the user's perspective.
  # For example, <tt>RULES[:rock][:scissors]</tt> is <tt>:win</tt>.
  RULES = {
    rock: {rock: :draw, paper: :lose, scissors: :win}.freeze,
    paper: {rock: :win, paper: :draw, scissors: :lose}.freeze,
    scissors: {rock: :lose, paper: :win, scissors: :draw}.freeze
  }.freeze

  # The favored player, or +nil+ for a fair match.
  attr_reader :cheater

  # The best-of setting, excluding draws.
  attr_reader :rounds

  # Points earned so far, keyed by <tt>:user</tt> and <tt>:computer</tt>.
  attr_reader :score

  # Number of tied rounds so far.
  attr_reader :draws

  # Points needed to win the match. A best-of-five match takes three points.
  attr_reader :points_to_win

  # The user's most recent move as a full symbol, or +nil+ before play.
  attr_reader :user_choice

  # The computer's most recent move as a full symbol, or +nil+ before play.
  attr_reader :computer_choice

  # The last result: <tt>:user</tt>, <tt>:computer</tt> or <tt>:draw</tt>.
  # Starts as +nil+.
  attr_reader :round_winner

  # The match winner, <tt>:user</tt> or <tt>:computer</tt>. Stays +nil+
  # until a player reaches #points_to_win.
  attr_reader :winner

  # Start a best-of match with an odd number of +rounds+.
  # Set +cheater+ to <tt>:user</tt> or <tt>:computer</tt> to favor that
  # player. When the opponent is one point away from winning, the favored
  # player can only win or draw the next round.
  #
  # Raises ArgumentError for an even round count or an unknown cheater.
  def initialize(cheater: nil, rounds: 3)
    if rounds.even?
      raise ArgumentError, "rounds must be odd"
    elsif ![nil, :user, :computer].include?(cheater)
      raise ArgumentError, "cheater must be :computer or :user"
    end

    @cheater = cheater
    @rounds = rounds
    @score = {user: 0, computer: 0}
    @draws = 0
    @points_to_win = (rounds.to_f / 2).ceil
  end

  # Play one round and return +self+. Pass a lowercase string or symbol
  # naming a move (rock, paper, scissors) or its first letter (r, p, s).
  #
  #   game = RoShamBo.new
  #   game.play("p").user_choice # => :paper
  #   game.play(:s).user_choice  # => :scissors
  #
  # Raises ArgumentError for an unrecognized move and RuntimeError if the
  # match has already ended.
  def play(input)
    raise "Game Over!" if over?

    @user_choice = sanitized_choice(input)
    @computer_choice = computer_turn(user_choice)
    @round_winner = determine_round_winner(@user_choice, @computer_choice)
    @winner = score.key(points_to_win) if score.value?(points_to_win)

    self
  end

  # Return +true+ once either player has won the match.
  def over?
    !winner.nil?
  end

  private

  def determine_round_winner(u_choice, c_choice)
    case RULES.dig(u_choice, c_choice)
    when :win then :user
    when :lose then :computer
    else :draw
    end.tap { |winner| (winner == :draw) ? @draws += 1 : score[winner] += 1 }
  end

  def sanitized_choice(input)
    case input.intern
    when :r, :rock then :rock
    when :p, :paper then :paper
    when :s, :scissors then :scissors
    else raise ArgumentError, "Invalid choice [(r)ock, (s)cissors, (p)aper]"
    end
  end

  def computer_turn(input)
    if cheater == :user && about_to_win?(:computer)
      cheat(input, :win)
    elsif cheater == :computer && about_to_win?(:user)
      cheat(input, :lose)
    else
      RULES.keys.sample
    end
  end

  def cheat(input, win_or_lose)
    (rand >= 0.33) ? RULES[input].key(win_or_lose) : RULES[input].key(:draw)
  end

  def about_to_win?(user)
    score[user] == points_to_win - 1
  end
end
