#!/usr/bin/env ruby

require 'csv'

class Piece
  attr_reader :name, :width, :height
  
  def initialize(name, width, height)
    @name = name
    @width = width.to_f
    @height = height.to_f
  end
  
  def dimensions
    [@width, @height]
  end
  
  def normalized_dimensions
    [@width, @height].sort
  end
  
  def to_s
    "#{@name} (#{@width} x #{@height})"
  end
end

class Box
  attr_reader :name, :pieces, :quantity
  
  def initialize(name, quantity = 1)
    @name = name
    @quantity = quantity.to_i
    @pieces = []
  end
  
  def add_piece(piece)
    @pieces << piece
  end
  
  def total_pieces_needed
    @pieces.map { |piece| [@piece, @quantity] }
  end
  
  def to_s
    "#{@name} (qty: #{@quantity}) - #{@pieces.size} piece types"
  end
end

class CutListProcessor
  def initialize(input_file)
    @input_file = input_file
    @boxes = []
  end

  def process
    read_csv
    generate_expanded_list
    generate_cut_list
  end

  private

  def read_csv
    CSV.foreach(@input_file, headers: true) do |row|
      box = Box.new(row['NAME'], row['Quantity'])
      
      # Create pieces for this box
      side_piece = Piece.new('Side', row['Side Width'], row['Side Height'])
      top_bottom_piece = Piece.new('Top/Bottom', row['Top/Bottom Width'], row['Top/Bottom Height'])
      back_piece = Piece.new('Back', row['Back Width'], row['Back Height'])
      
      # Add pieces to the box
      box.add_piece(side_piece)
      box.add_piece(top_bottom_piece)
      box.add_piece(back_piece)
      
      @boxes << box
    end
  end

  def generate_expanded_list
    output_file = 'expanded_list.csv'
    
    CSV.open(output_file, 'w') do |csv|
      # Write header
      csv << ['Name', 'Piece', 'Width', 'Height', 'Quantity']
      
      @boxes.each do |box|
        box.pieces.each do |piece|
          # Calculate quantity based on piece type
          piece_quantity = case piece.name
                          when 'Side' then 2 * box.quantity
                          when 'Top/Bottom' then 2 * box.quantity
                          when 'Back' then 1 * box.quantity
                          else 1 * box.quantity  # default fallback
                          end
          
          csv << [
            box.name,
            piece.name,
            piece.width,
            piece.height,
            piece_quantity
          ]
        end
      end
    end
    
    puts "Expanded cut list generated: #{output_file}"
  end

  def generate_cut_list
    output_file = 'cut_list.csv'
    
    # Hash to store consolidated pieces: {[smaller_dim, larger_dim] => quantity}
    consolidated_pieces = Hash.new(0)
    
    @boxes.each do |box|
      box.pieces.each do |piece|
        # Calculate quantity based on piece type
        piece_quantity = case piece.name
                        when 'Side' then 2 * box.quantity
                        when 'Top/Bottom' then 2 * box.quantity
                        when 'Back' then 1 * box.quantity
                        else 1 * box.quantity  # default fallback
                        end
        
        # Use normalized dimensions (smallest to largest)
        normalized_key = piece.normalized_dimensions
        consolidated_pieces[normalized_key] += piece_quantity
      end
    end
    
    CSV.open(output_file, 'w') do |csv|
      # Write header
      csv << ['Smaller Dimension', 'Larger Dimension', 'Quantity']
      
      # Sort by smaller dimension, then larger dimension for consistent output
      consolidated_pieces.sort.each do |(smaller_dim, larger_dim), quantity|
        csv << [smaller_dim, larger_dim, quantity]
      end
    end
    
    puts "Consolidated cut list generated: #{output_file}"
  end
end

# Main execution
if ARGV.length != 1
  puts "Usage: ruby cut-list.rb <input_csv_file>"
  exit 1
end

input_file = ARGV[0]

unless File.exist?(input_file)
  puts "Error: File '#{input_file}' not found"
  exit 1
end

processor = CutListProcessor.new(input_file)
processor.process
