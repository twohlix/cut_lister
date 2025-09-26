#!/usr/bin/env ruby

require 'csv'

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
      box = {
        name: row['NAME'],
        quantity: row['Quantity'].to_i,
        side_width: row['Side Width'].to_f,
        side_height: row['Side Height'].to_f,
        top_bottom_width: row['Top/Bottom Width'].to_f,
        top_bottom_height: row['Top/Bottom Height'].to_f,
        back_width: row['Back Width'].to_f,
        back_height: row['Back Height'].to_f
      }
      @boxes << box
    end
  end

  def generate_expanded_list
    output_file = 'expanded_list.csv'
    
    CSV.open(output_file, 'w') do |csv|
      # Write header
      csv << ['Name', 'Piece', 'Width', 'Height', 'Quantity']
      
      @boxes.each do |box|
        box_quantity = box[:quantity]
        
        # Sides (2 per box)
        csv << [
          box[:name],
          'Side',
          box[:side_width],
          box[:side_height],
          2 * box_quantity
        ]
        
        # Top/Bottom (2 per box)
        csv << [
          box[:name],
          'Top/Bottom',
          box[:top_bottom_width],
          box[:top_bottom_height],
          2 * box_quantity
        ]
        
        # Back (1 per box)
        csv << [
          box[:name],
          'Back',
          box[:back_width],
          box[:back_height],
          1 * box_quantity
        ]
      end
    end
    
    puts "Expanded cut list generated: #{output_file}"
  end

  def generate_cut_list
    output_file = 'cut_list.csv'
    
    # Hash to store consolidated pieces: {[width, height] => quantity}
    consolidated_pieces = Hash.new(0)
    
    @boxes.each do |box|
      box_quantity = box[:quantity]
      
      # Add sides (2 per box)
      side_key = [box[:side_width], box[:side_height]]
      consolidated_pieces[side_key] += 2 * box_quantity
      
      # Add top/bottom pieces (2 per box)
      top_bottom_key = [box[:top_bottom_width], box[:top_bottom_height]]
      consolidated_pieces[top_bottom_key] += 2 * box_quantity
      
      # Add back pieces (1 per box)
      back_key = [box[:back_width], box[:back_height]]
      consolidated_pieces[back_key] += 1 * box_quantity
    end
    
    CSV.open(output_file, 'w') do |csv|
      # Write header
      csv << ['Width', 'Height', 'Quantity']
      
      # Sort by width, then height for consistent output
      consolidated_pieces.sort.each do |(width, height), quantity|
        csv << [width, height, quantity]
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
